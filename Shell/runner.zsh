#!/bin/zsh
# Exit Zero runner: runs one piece of learner code in a sandbox and reports what happened.
#
#   zsh Shell/runner.zsh job.json [result.json]
#
# Everything a level runs (learner code, solutions, starters, Predict snippets, setup.sh and
# check.zsh) goes through here. Needs only macOS: zsh 5.9, /usr/bin/jq, /usr/bin/sandbox-exec,
# and /usr/bin/perl (one line, to give the run its own process group).
#
# ── job.json ───────────────────────────────────────────────────────────────────────────────
#   shell         "bash" (Homebrew Bash 5) | "bash3" (/bin/bash 3.2) | "zsh"   default "bash"
#   shell_path    optional path to the shell, overriding the default for `shell`
#   code          the learner's script (run as a file: <shell> script.sh args < stdin)
#   args          list of arguments                                            default []
#   stdin         text fed to standard input                                   default ""
#   setup         optional setup.sh text, run silently with Bash 5 in the sandbox first
#   files         optional folder whose contents are copied into the work folder (fixtures)
#   checks        optional check.zsh text, using the helpers in checks.zsh
#   time_limit    seconds of wall-clock time for the code (checks get the same again)  default 10
#   trace         true to capture an xtrace of the run                         default false
#   output_limit  bytes kept of stdout and of stderr (the rest is drained and counted)  default 262144
#   work_root     folder to make the run folder in                             default $TMPDIR
#   keep          true to keep the run folder afterwards (for debugging)       default false
#   mode          "script" (default): run `code` as a file and report, as described here.
#                 "terminal": start a live shell (`<shell> -s`) in the sandbox that reads commands
#                 from the runner's own stdin and writes straight to its stdout and stderr, until it
#                 exits or the runner is stopped. SIGUSR1 to the runner sends SIGINT to everything
#                 the shell has started, but not to the shell itself (Ctrl-C). No result.json. `code` and `args` are
#                 ignored; there's no wall-clock limit (the app stops long commands itself), only
#                 the process, file-size and a 10-minute CPU limit.
#   history       terminal levels' Check: the commands typed, for expect_history (one per line)
#   capture_files true to return the text of small files in the work folder after the run
#                 (the app's file viewer)                                      default false
#
# ── result.json ────────────────────────────────────────────────────────────────────────────
#   status        "ok" (the shell exited by itself; see exit_code) | "timeout" | "killed"
#                 (ended by a signal) | "sandbox_unavailable" (nothing was run) | "runner_error"
#   message       a plain-English note for anything but "ok"
#   exit_code     the shell's exit status (null if it never exited by itself)
#   signal        the signal that ended it, if any
#   duration      seconds
#   stdout, stderr          text (trace lines removed from stderr)
#   stdout_bytes, stderr_bytes, stdout_truncated, stderr_truncated
#   interleaved   [{stream: "out"|"err", text}] in the order the shell wrote them (up to the limit)
#   trace         xtrace lines, if asked for
#   state         {vars, functions, aliases, options, pwd} as the shell printed them at exit, or
#                 {skipped: true, reason} if the script replaced the EXIT trap or was killed
#   files         {path: text} for text files up to 64 KB after the run (when capture_files;
#                 at most 1 MB in all; files containing NUL bytes are left out)
#   tree_before, tree_after   [{path, type: file|dir|link, size, mode, hash, target}] of the
#                 work folder before the code ran (after setup) and after
#   mocks         [{cmd, args}] calls to the stand-in commands in mocks/
#   checks        [{label, passed, message, step, internal}] (only when the job had checks)
#   reruns        [{args, status, exit}] for each run_script the checks did
#   badges        badge ids the checks asked for with `badge ID`
#   passed        true when there were checks and every one passed with none internal
#   run_folder    the run folder, when keep was true
#
# ── Safety (PLAN.md §2) ────────────────────────────────────────────────────────────────────
# A fresh run folder (work/ is the working folder, home/ the fake HOME with home/tmp as TMPDIR,
# sys/ the read-only script, prelude and mocks). A clean environment (env -i with a fixed PATH,
# LANG and TERM=dumb). sandbox-exec with a generated profile: writes only inside work/ and home/
# (and /dev/null, /dev/tty); no network; no reading the real home folder, other users, external
# volumes or other temporary files; no signals to processes outside the sandbox; no Apple Events
# and no looking up system services except user/group lookups, so `open`, `osascript` talking
# to apps and the clipboard can't reach outside. Setuid programs (sudo, ps) can't run in the
# sandbox at all. Limits: wall-clock (the whole process group is killed), CPU time, processes
# (a fork bomb hits the ceiling), file size, and kept output. If sandbox-exec is missing or
# fails its self-test, nothing runs: status "sandbox_unavailable". There is no unsandboxed path.

emulate -L zsh
setopt extendedglob nonomatch pipefail
export LC_NUMERIC=C
zmodload zsh/zselect zsh/system zsh/datetime zsh/stat || { print -u2 "runner: zsh modules missing"; exit 70 }

readonly HERE=${0:A:h}
readonly JQ=/usr/bin/jq
readonly PERL=/usr/bin/perl
readonly SANDBOX_EXEC=${EXITZERO_SANDBOX_EXEC:-/usr/bin/sandbox-exec}   # overridable only so tests can prove the refusal
readonly MAX_TREE=5000          # entries kept in a tree snapshot
readonly HASH_LIMIT=1048576     # files up to this size get a content hash
readonly FILE_SIZE_LIMIT=$(( 50 * 1024 * 1024 ))   # biggest single file the code may write
readonly EXTRA_PROCESSES=128    # processes the code may add on top of what this user already runs

job=${1:?usage: runner.zsh job.json [result.json]}
job=${job:A}
result=${2:-${job:h}/result.json}
result=${result:A}

# ── Small helpers ─────────────────────────────────────────────────────────────────────────

# Writes a result with only a status and a message (for failures before anything ran).
fail_early() {   # status message
  $JQ -n --arg s $1 --arg m $2 '{status: $s, message: $m, exit_code: null, signal: null, duration: 0,
      stdout: "", stderr: "", stdout_bytes: 0, stderr_bytes: 0, stdout_truncated: false,
      stderr_truncated: false, interleaved: [], trace: [], state: {skipped: true, reason: $m},
      tree_before: [], tree_after: [], files: {}, mocks: [], checks: [], reruns: [], badges: [], passed: false}' > $result
  exit 0
}

jfield() { $JQ -r "$1" $job }   # one field of the job as raw text

# A file listing of a folder as JSON, one object per entry, paths relative to the folder.
# Names are passed to jq NUL-separated, so spaces, quotes and newlines in names are safe.
snapshot() {   # dir > json
  local dir=$1 rel type size mode hash target p
  local -a st entries
  entries=( $dir/**/*(DN) )
  (( $#entries > MAX_TREE )) && entries=( ${entries[1,MAX_TREE]} )
  {
    for p in $entries; do
      rel=${p#$dir/}
      zstat -L -A st +mode $p 2>/dev/null || continue
      mode=${st[1]}
      if [[ -L $p ]]; then type=link; target=$(zstat -L +link $p 2>/dev/null); size=0; hash=""
      elif [[ -d $p ]]; then type=dir; target=""; size=0; hash=""
      else
        type=file; target=""; size=$(zstat -L +size $p)
        if (( size <= HASH_LIMIT )) && [[ -r $p ]]; then hash=$(/sbin/md5 -q -- $p 2>/dev/null); else hash=""; fi
      fi
      printf '%s\0%s\0%s\0%s\0%s\0%s\0' $rel $type $size $(( [##8] mode & 8#7777 )) "$hash" "$target"
    done
  } | $JQ -Rs 'split("\u0000") | .[:-1] | [range(0; length; 6) as $i | .[$i:$i+6]
      | {path: .[0], type: .[1], size: (.[2] | tonumber), mode: .[3],
         hash: (if .[4] == "" then null else .[4] end), target: (if .[5] == "" then null else .[5] end)}]'
}

# The sandbox profile. Paths are real paths (/private/var/…), which is what the kernel checks.
make_profile() {   # run-folder [extra writable folder…] > profile
  local run=$1; shift
  local tmproot=${${TMPDIR:-/tmp}:A}
  local realhome=${HOME:A}
  local w writable=""
  for w in $run/work $run/home $@; do writable+=" (subpath \"$w\")"; done
  cat <<EOF
(version 1)
(allow default)
(deny network*)
(deny file-write*)
(allow file-write*$writable
  (literal "/dev/null") (literal "/dev/tty") (literal "/dev/dtracehelper"))
(deny file-read-data (subpath "/Users") (subpath "/Volumes") (subpath "$realhome")
  (subpath "$tmproot") (subpath "/private/tmp") (subpath "/private/var/folders"))
(allow file-read-data (subpath "$run"))
(deny signal)
(allow signal (target same-sandbox))
(deny appleevent-send)
(deny mach-lookup)
(allow mach-lookup (global-name "com.apple.system.opendirectoryd.libinfo")
  (global-name "com.apple.system.notification_center"))
EOF
}

# ── Read the job ──────────────────────────────────────────────────────────────────────────
[[ -r $job ]] || { print -u2 "runner: can't read $job"; exit 64 }
$JQ -e 'type == "object"' $job >/dev/null 2>&1 || fail_early runner_error "The job file isn't a JSON object."

shell_kind=$(jfield '.shell // "bash"')
case $shell_kind in
  bash) shell_path=/opt/homebrew/bin/bash; ext=sh ;;
  bash3) shell_path=/bin/bash; ext=sh ;;
  zsh) shell_path=/bin/zsh; ext=zsh ;;
  *) fail_early runner_error "Unknown shell \"$shell_kind\" (use bash, bash3 or zsh)." ;;
esac
custom_shell=$(jfield '.shell_path // ""')
[[ -n $custom_shell ]] && shell_path=$custom_shell
[[ -x $shell_path ]] || fail_early runner_error "The shell isn't installed at $shell_path."

time_limit=$(jfield '.time_limit // 10')
output_limit=$(jfield '.output_limit // 262144')
want_trace=$(jfield '.trace // false')
keep=$(jfield '.keep // false')
capture_files=$(jfield '.capture_files // false')
mode=$(jfield '.mode // "script"')
[[ $mode == (script|terminal) ]] || fail_early runner_error "Unknown mode \"$mode\" (use script or terminal)."
fixtures=$(jfield '.files // ""')
work_root=$(jfield '.work_root // ""')
[[ -n $work_root ]] || work_root=${TMPDIR:-/tmp}

# ── Refuse without a working sandbox ──────────────────────────────────────────────────────
[[ -x $SANDBOX_EXEC ]] || fail_early sandbox_unavailable \
  "sandbox-exec wasn't found at $SANDBOX_EXEC, so Exit Zero won't run any code (it never runs code unsandboxed)."
[[ -x $PERL ]] || fail_early runner_error "/usr/bin/perl is missing; it is needed to give each run its own process group."

# ── The run folder ────────────────────────────────────────────────────────────────────────
run=$(mktemp -d "${work_root%/}/exitzero-run.XXXXXX") || fail_early runner_error "Couldn't make a run folder in $work_root."
run=${run:A}
cleanup() {
  [[ -n ${pgid-} ]] && kill -KILL -$pgid 2>/dev/null
  if [[ $keep != true && -n $run && $run == */exitzero-run.* ]]; then
    chmod -R u+rwX $run 2>/dev/null
    /bin/rm -rf -- $run
  fi
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP

mkdir -p $run/{work,home/tmp,home/.exitzero/state,sys/mocks,sys/zdot,meta,runs}
cp $HERE/prelude.bash $HERE/prelude.zsh $run/sys/
print -r -- "source ${(q)run}/sys/prelude.zsh" > $run/sys/zdot/.zshenv
cp $HERE/mocks/*(N.) $run/sys/mocks/ 2>/dev/null
mocks=( $run/sys/mocks/*(N.) ); (( $#mocks )) && chmod 755 $mocks
$JQ -j '.code // ""' $job > $run/sys/script.$ext
$JQ -j '.stdin // ""' $job > $run/sys/stdin
setup_text=$($JQ -r '.setup // empty' $job)
[[ -n $setup_text ]] && $JQ -j '.setup' $job > $run/sys/setup.sh
check_text=$($JQ -r '.checks // empty' $job)
[[ -n $check_text ]] && $JQ -j '.checks' $job > $run/sys/check.zsh
cp $HERE/checks.zsh $run/sys/checks.zsh 2>/dev/null
$JQ -e 'has("history")' $job >/dev/null 2>&1 && $JQ -r '.history[]' $job > $run/sys/history
args=( "${(@f)$($JQ -r '(.args // [])[] | @json' $job)}" )
args=( ${args:#} )
typeset -a argv_list
for a in $args; do v="$(print -r -- $a | $JQ -j '.'; print -n x)"; argv_list+=( "${v%x}" ); done   # keeps trailing newlines

if [[ -n $fixtures ]]; then
  [[ -d $fixtures ]] || fail_early runner_error "The level's files folder $fixtures doesn't exist."
  cp -R $fixtures/. $run/work/ 2>/dev/null
  cp -R $fixtures $run/sys/fixture 2>/dev/null
fi

profile=$run/sys/learner.sb
make_profile $run > $profile
check_profile=$run/sys/check.sb
make_profile $run $run/runs > $check_profile

# Self-test: the sandbox must start and must block a write outside the run folder.
if ! $SANDBOX_EXEC -f $profile /usr/bin/true 2>/dev/null; then
  fail_early sandbox_unavailable "sandbox-exec couldn't apply Exit Zero's sandbox profile, so no code was run."
fi
if $SANDBOX_EXEC -f $profile /usr/bin/touch $run/meta/escape-test 2>/dev/null || [[ -e $run/meta/escape-test ]]; then
  fail_early sandbox_unavailable "The sandbox didn't block a test write outside the run folder, so no code was run."
fi

# The environment every sandboxed shell starts with.
current_processes=$(/bin/ps -U $UID -o pid= 2>/dev/null | wc -l)
process_limit=$(( current_processes + EXTRA_PROCESSES ))
base_env=(
  PATH=$run/sys/mocks:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin
  HOME=$run/home TMPDIR=$run/home/tmp USER=${USER:-driver} LOGNAME=${USER:-driver}
  TMPPREFIX=$run/home/tmp/zsh   # zsh's here-documents and =(…) go here, not /tmp (blocked)
  LANG=en_US.UTF-8 TERM=dumb SHELL=$shell_path
  EXITZERO_RUN=$run EXITZERO_MOCK_LOG=$run/home/.exitzero/mocks.log
)

# ── Running something sandboxed, with capture ─────────────────────────────────────────────
# Starts `cmd…` in its own process group, under the profile, with limits; feeds stdin; reads
# stdout and stderr as they arrive (keeping up to output_limit of each, plus an interleaved
# log); kills the whole group at the deadline, or shortly after the main process exits if
# leftovers (background jobs) still hold the output open. Sets: r_status r_exit r_signal
# r_duration r_out_bytes r_err_bytes.
run_sandboxed() {   # out-prefix stdin-file limit-seconds profile cwd [env…] -- cmd…
  setopt localoptions nomultibyte   # count and cut output in bytes, not characters
  local prefix=$1 stdin_file=$2 limit=$3 prof=$4 cwd=$5; shift 5
  local -a envs; while [[ $1 != -- ]]; do envs+=$1; shift; done; shift
  local fifo_o=$prefix.fo fifo_e=$prefix.fe
  /usr/bin/mkfifo $fifo_o $fifo_e
  : > $prefix.out; : > $prefix.err; : > $prefix.log
  local start=$EPOCHREALTIME
  (
    ulimit -t $(( ${limit%.*} * 2 + 2 )) 2>/dev/null
    ulimit -u $process_limit 2>/dev/null
    ulimit -f $(( FILE_SIZE_LIMIT / 512 )) 2>/dev/null
    cd $cwd || exit 71
    exec $PERL -e 'setpgrp(0, 0); $SIG{INT} = $SIG{QUIT} = "DEFAULT"; exec @ARGV or die "exec: $!\n"' \
      /usr/bin/env -i $base_env $envs $SANDBOX_EXEC -f $prof "$@" < $stdin_file > $fifo_o 2> $fifo_e
  ) &
  local pid=$!
  pgid=$pid
  local fo fe
  exec {fo}<$fifo_o {fe}<$fifo_e
  local deadline=$(( start + limit )) exited_at="" timed_out=0 data tag x now kept_o=0 kept_e=0
  local -i bytes_o=0 bytes_e=0 log_bytes=0 log_cap=$(( output_limit * 2 ))
  local last_tag=""
  while (( fo >= 0 || fe >= 0 )); do
    local -a fds=(); (( fo >= 0 )) && fds+=$fo; (( fe >= 0 )) && fds+=$fe
    if zselect -t 10 -r $fds 2>/dev/null; then
      for x in $reply; do
        [[ $x == -r ]] && continue
        if (( x == fo )); then tag=o; else tag=e; fi
        if sysread -i $x -s 65536 data; then
          if [[ $tag == o ]]; then
            if (( bytes_o < output_limit )); then print -rn -- ${data[1,output_limit-bytes_o]} >> $prefix.out; fi
            bytes_o+=${#data}
          else
            if (( bytes_e < output_limit )); then print -rn -- ${data[1,output_limit-bytes_e]} >> $prefix.err; fi
            bytes_e+=${#data}
          fi
          if (( log_bytes < log_cap )); then
            data=${data[1,log_cap-log_bytes]}
            log_bytes+=${#data}
            if [[ $tag == $last_tag ]]; then print -rn -- ${data//$'\0'/$'�'} >> $prefix.log
            else print -rn -- $'\0'$tag${data//$'\0'/$'�'} >> $prefix.log; fi
            last_tag=$tag
          fi
        else
          if (( x == fo )); then exec {fo}<&-; fo=-1; else exec {fe}<&-; fe=-1; fi
        fi
      done
    fi
    now=$EPOCHREALTIME
    if (( !timed_out && now > deadline )); then
      timed_out=1
      kill -TERM -$pgid 2>/dev/null; sleep 0.3; kill -KILL -$pgid 2>/dev/null
    fi
    if [[ -z $exited_at ]] && [[ ${$(/bin/ps -o stat= -p $pid 2>/dev/null)// /} == (Z*|) ]]; then exited_at=$now; fi
    # The main process is done but something it left running still holds the output open.
    if [[ -n $exited_at ]] && (( now - exited_at > 0.3 )); then kill -KILL -$pgid 2>/dev/null; fi
    if (( timed_out && now > deadline + 3 )); then   # nothing more will come
      (( fo >= 0 )) && { exec {fo}<&-; fo=-1 }
      (( fe >= 0 )) && { exec {fe}<&-; fe=-1 }
    fi
  done
  wait $pid 2>/dev/null
  local code=$?
  # Anything left behind (a fork bomb can be mid-fork when the first kill lands).
  local tries=0
  while /usr/bin/pgrep -g $pgid >/dev/null 2>&1 && (( tries++ < 40 )); do
    kill -KILL -$pgid 2>/dev/null; sleep 0.05
  done
  r_duration=$(( EPOCHREALTIME - start ))
  r_out_bytes=$bytes_o; r_err_bytes=$bytes_e
  r_signal=null; r_exit=null
  if (( timed_out )); then
    r_status=timeout
  elif (( code > 128 && code < 160 )); then
    r_status=killed; r_signal=$(( code - 128 ))
  else
    r_status=ok; r_exit=$code
  fi
  /bin/rm -f -- $fifo_o $fifo_e
}

# ── Setup ─────────────────────────────────────────────────────────────────────────────────
if [[ -f $run/sys/setup.sh ]]; then
  : > $run/meta/empty
  run_sandboxed $run/meta/setup $run/meta/empty $time_limit $profile $run/work -- /opt/homebrew/bin/bash $run/sys/setup.sh
  if [[ $r_status != ok || $r_exit != 0 ]]; then
    fail_early runner_error "The level's setup.sh failed ($r_status, exit ${r_exit}): $(head -c 400 $run/meta/setup.err)"
  fi
fi

snapshot $run/work > $run/meta/tree_before.json

# ── The learner's run ─────────────────────────────────────────────────────────────────────
run_env=( EXITZERO_STATE_DIR=$run/home/.exitzero/state )
[[ $want_trace == true ]] && run_env+=( EXITZERO_TRACE=1 )
case $shell_kind in
  bash|bash3) run_env+=( BASH_ENV=$run/sys/prelude.bash ) ;;
  zsh) run_env+=( ZDOTDIR=$run/sys/zdot ) ;;
esac

# A terminal level's live shell: commands arrive on our stdin; output goes straight back.
if [[ $mode == terminal ]]; then
  exec {term_in}<&0
  (
    ulimit -t 600 2>/dev/null
    ulimit -u $process_limit 2>/dev/null
    ulimit -f $(( FILE_SIZE_LIMIT / 512 )) 2>/dev/null
    cd $run/work || exit 71
    exec $PERL -e 'setpgrp(0, 0); $SIG{INT} = $SIG{QUIT} = "DEFAULT"; exec @ARGV or die "exec: $!\n"' \
      /usr/bin/env -i $base_env $run_env $SANDBOX_EXEC -f $profile $shell_path -s
  ) <&$term_in &
  pid=$!
  pgid=$pid
  # Ctrl-C: SIGINT to everything the shell started, but not the shell itself (a shell reading
  # commands from a pipe would quit on SIGINT, losing its variables and folder).
  trap 'for p in $(/usr/bin/pgrep -g $pgid); do (( p != pgid )) && kill -INT $p 2>/dev/null; done' USR1
  while kill -0 $pid 2>/dev/null && [[ ${$(/bin/ps -o stat= -p $pid 2>/dev/null)// /} != Z* ]]; do
    wait $pid 2>/dev/null
  done
  exit 0
fi

run_sandboxed $run/meta/main $run/sys/stdin $time_limit $profile $run/work $run_env -- \
  $shell_path $run/sys/script.$ext "${argv_list[@]}"
main_status=$r_status main_exit=$r_exit main_signal=$r_signal main_duration=$r_duration
main_out_bytes=$r_out_bytes main_err_bytes=$r_err_bytes

snapshot $run/work > $run/meta/tree_after.json

# The text of small files, for the file viewer: one jq call over a NUL-separated stream of
# path, text, path, text…
: > $run/meta/files.bin
if [[ $capture_files == true ]]; then
  () {
    setopt localoptions nomultibyte
    local f rel body
    local -i total=0 size
    for f in $run/work/**/*(D.N); do
      size=$(zstat +size $f 2>/dev/null) || continue
      (( size <= 65536 && total + size <= 1048576 )) || continue
      body=$(<$f; print -n x) 2>/dev/null || continue
      body=${body%x}
      [[ $body == *$'\0'* ]] && continue
      total+=size
      printf '%s\0%s\0' ${f#$run/work/} $body >> $run/meta/files.bin
    done
  }
fi
$JQ -Rs 'split("\u0000") | .[:-1] | [range(0; length; 2) as $i | {key: .[$i], value: .[$i+1]}] | from_entries' \
  $run/meta/files.bin > $run/meta/files.json

# ── Checks ────────────────────────────────────────────────────────────────────────────────
: > $run/meta/checks.jsonl
has_checks=false
if [[ -f $run/sys/check.zsh ]]; then
  has_checks=true
  # Facts the checks read: the main run's results (copied into sys/, which the checks can read
  # but not change), and where things are.
  cp $run/meta/main.out $run/sys/main.out; cp $run/meta/main.err $run/sys/main.err
  print -rn -- ${main_exit:-} > $run/sys/main.exit
  print -rn -- $main_status > $run/sys/main.status
  cp $run/meta/tree_before.json $run/meta/tree_after.json $run/sys/
  cp -R $run/home/.exitzero/state $run/sys/state 2>/dev/null
  cp $run/home/.exitzero/mocks.log $run/sys/mocks.log 2>/dev/null
  check_env=(
    EXITZERO_SYS=$run/sys EXITZERO_WORK=$run/work EXITZERO_RUNS=$run/runs
    EXITZERO_SHELL=$shell_path EXITZERO_SHELL_KIND=$shell_kind EXITZERO_EXT=$ext
    EXITZERO_TIME_LIMIT=$time_limit
  )
  # Results come back on fd 3, opened here outside the sandbox, so code the checks run again
  # (with fd 3 closed) can't forge them.
  exec 3>>$run/meta/checks.jsonl
  : > $run/meta/empty
  run_sandboxed $run/meta/check $run/meta/empty $(( time_limit * 3 + 10 )) $check_profile $run/work $check_env -- \
    /bin/zsh -f -c 'source "$EXITZERO_SYS/checks.zsh" && source "$EXITZERO_SYS/check.zsh"; __ez_finish'
  exec 3>&-
  check_status=$r_status check_exit=$r_exit
  if [[ $check_status != ok || $check_exit != 0 ]]; then
    $JQ -cn --arg m "check.zsh stopped early ($check_status, exit ${check_exit}): $(head -c 600 $run/meta/check.err)" \
      '{label: "check.zsh ran to the end", passed: false, message: $m, step: null, internal: true}' >> $run/meta/checks.jsonl
  elif [[ -s $run/meta/check.err ]]; then
    $JQ -cn --arg m "check.zsh printed errors: $(head -c 600 $run/meta/check.err | sed "s|$run/sys/||g")" \
      '{label: "check.zsh ran cleanly", passed: false, message: $m, step: null, internal: true}' >> $run/meta/checks.jsonl
  elif [[ $($JQ -s '[.[] | select(.kind == null)] | length' $run/meta/checks.jsonl 2>/dev/null) == 0 ]]; then
    $JQ -cn '{label: "check.zsh reported checks", passed: false, message: "check.zsh finished without reporting any checks.",
      step: null, internal: true}' >> $run/meta/checks.jsonl
  fi
fi

# ── Result ────────────────────────────────────────────────────────────────────────────────
state_dir=$run/home/.exitzero/state
if [[ -f $state_dir/vars ]]; then
  $JQ -n --rawfile v $state_dir/vars --rawfile f $state_dir/functions --rawfile a $state_dir/aliases \
    --rawfile o $state_dir/options --rawfile p $state_dir/pwd \
    '{skipped: false, vars: $v, functions: $f, aliases: $a, options: $o, pwd: $p}' > $run/meta/state.json
else
  reason="No final state: the script replaced the EXIT trap, or it was stopped before the trap could run."
  $JQ -n --arg r $reason '{skipped: true, reason: $r}' > $run/meta/state.json
fi

if [[ -s $run/home/.exitzero/mocks.log ]]; then
  $JQ -cs '.' $run/home/.exitzero/mocks.log > $run/meta/mocks.json 2>/dev/null || print '[]' > $run/meta/mocks.json
else
  print '[]' > $run/meta/mocks.json
fi

case $main_status in
  ok) message="" ;;
  timeout) message="Stopped after the ${time_limit}-second time limit. Is there a loop that never ends, or a command waiting for input?" ;;
  killed) message="The shell was ended by signal $main_signal." ;;
esac

$JQ -n \
  --arg status $main_status --arg message "$message" \
  --argjson exit_code ${main_exit:-null} --argjson signal ${main_signal:-null} \
  --argjson duration $(printf '%.3f' $main_duration) \
  --rawfile out $run/meta/main.out --rawfile err $run/meta/main.err --rawfile log $run/meta/main.log \
  --argjson out_bytes $main_out_bytes --argjson err_bytes $main_err_bytes --argjson limit $output_limit \
  --slurpfile before $run/meta/tree_before.json --slurpfile after $run/meta/tree_after.json \
  --slurpfile files $run/meta/files.json \
  --slurpfile state $run/meta/state.json --slurpfile mocks $run/meta/mocks.json \
  --rawfile checks $run/meta/checks.jsonl --argjson has_checks $has_checks \
  --arg run_folder "$([[ $keep == true ]] && print -r -- $run)" \
  --arg script_path $run/sys/script.$ext --arg script_name script.$ext '
  # Error messages and zsh trace lines name the script by its path in the run folder; show
  # just its name instead.
  def short: split($script_path) | join($script_name);
  def is_trace: startswith("\u001f");
  def untrace: sub("^(?<m>\u001f+)\\+ "; (.m | gsub("\u001f"; "+")) + " ") | sub("^\u001f+"; "");
  # Split stderr into lines, keeping each line ending, so trace lines can be lifted out.
  def lines_keep: [scan("[^\n]*\n|[^\n]+$")];
  ($err | short | lines_keep) as $err_lines
  | ($checks | split("\n") | map(select(length > 0) | fromjson)) as $records
  | ($records | map(select(.kind == null))) as $check_list
  | {
      status: $status,
      message: (if $message == "" then null else $message end),
      exit_code: $exit_code, signal: $signal, duration: $duration,
      stdout: $out,
      stderr: ($err_lines | map(select(is_trace | not)) | join("")),
      stdout_bytes: $out_bytes, stderr_bytes: $err_bytes,
      stdout_truncated: ($out_bytes > $limit), stderr_truncated: ($err_bytes > $limit),
      interleaved: ($log | split("\u0000") | .[1:]
                   | map({stream: (if .[0:1] == "o" then "out" else "err" end), text: .[1:]})
                   | map(if .stream == "err" then .text |= short else . end)
                   | map(if .stream == "err" then .text |= (lines_keep | map(select(is_trace | not)) | join("")) else . end)
                   | map(select(.text != ""))),
      trace: ($err_lines | map(select(is_trace) | rtrimstr("\n") | untrace)),
      state: $state[0],
      tree_before: $before[0], tree_after: $after[0], files: $files[0],
      mocks: $mocks[0],
      checks: $check_list,
      reruns: ($records | map(select(.kind == "run") | del(.kind))),
      badges: ($records | map(select(.kind == "badge") | .id) | unique),
      passed: ($has_checks and ($check_list | length > 0) and ($check_list | all(.passed and (.internal | not)))),
      run_folder: (if $run_folder == "" then null else $run_folder end)
    }' > $result.partial && mv $result.partial $result || fail_early runner_error "Couldn't write the result."
exit 0
