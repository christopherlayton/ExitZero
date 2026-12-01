# Exit Zero check helpers, for a level's check.zsh.
#
# The runner runs check.zsh with zsh (no startup files) inside the same sandbox as the learner's
# code, after the learner's run, with the work folder as the current folder. Each helper reports
# one check; a helper never stops check.zsh, so every check is reported. Results go to the
# runner on fd 3, which the learner's code never has.
#
# Every helper takes optional `--label "…"` (what the check is, shown in the Checks tab) and
# `--message "…"` (what to tell the learner when it fails, instead of the default) anywhere in
# its arguments. A helper used wrongly reports an *internal* failure: a broken level, not a
# learner mistake. So does anything check.zsh prints to stderr, and check.zsh stopping early.
#
# ── What the checks look at ───────────────────────────────────────────────────────────────
# By default, the learner's run (the one shown in the Terminal tab). `run_script` runs the
# learner's script again in a fresh copy of the level's files (e.g. with a filename with spaces,
# or other arguments), and later checks look at that run until the next `run_script` or
# `use_main_run`.
#
#   step N                         Long Haul: the checks after this belong to step N
#   run_script [--args A B … --] [--stdin TEXT]
#                                  run the learner's script again, fresh; later checks use it
#   use_main_run                   go back to the learner's own run
#
#   expect_exit N                  the exit status is N
#   expect_stdout [MODE] TEXT      MODE: --exact (default; a missing final newline is forgiven),
#                                  --line (some line equals TEXT), --contains, --regex (ERE)
#   expect_stderr [MODE] TEXT      the same, for stderr
#   expect_stderr_empty            nothing on stderr
#   expect_file PATH [--content TEXT | --contains TEXT | --regex ERE]
#   expect_no_file PATH            PATH doesn't exist (not even as a folder or link)
#   expect_dir PATH                PATH is a folder
#   expect_mode PATH OCTAL         e.g. expect_mode run.sh 755
#   expect_tree LISTING            the whole work folder: one path per line, folders end in /,
#                                  in any order (hidden files count)
#   expect_unchanged PATH          the file is exactly as it was before the script ran
#   expect_var NAME [VALUE]        at exit, NAME is set (to VALUE); --unset: NAME isn't set;
#                                  --array: VALUE is the elements joined by single spaces
#   expect_function NAME           at exit, a function NAME is defined
#   expect_pwd FOLDER              at exit, the shell is in FOLDER (relative to where it started;
#                                  `.` for the starting folder)
#   call_function NAME [ARGS…] [--stdout TEXT] [--status N]
#                                  source the script in a fresh run, call NAME ARGS, compare
#   expect_used TOKEN…             the learner's code uses these words in sequence (parsed by
#                                  zsh, so comments and quoted strings don't count)
#   expect_not_used TOKEN…         …and the opposite
#   expect_history PATTERN         terminal levels: some command typed matches PATTERN (zsh glob)
#   expect_mock_called CMD [ARG…]  a stand-in command (open, sudo, …) was called; with ARGs,
#                                  with each ARG among its arguments
#   expect_shellcheck_clean [--allow SC2086,SC2034]
#                                  ShellCheck finds nothing (Bash levels only)
#   check_that COMMAND…            passes when COMMAND succeeds (needs --label)
#   badge ID                       if the level is cleared by this Check, award a run-based badge
#                                  (e.g. `badge safe-hands` after checking a dry run came first)
#
# Every run_script also reports its arguments and exit status to the app (for the Exit Zero and
# Spaces in Filenames Survivor badges); those records aren't checks.

emulate -L zsh
setopt extendedglob nonomatch
zmodload zsh/datetime zsh/stat

typeset -g __ez_step=1 __ez_reported=0
typeset -g __ez_ctx_out=$EXITZERO_SYS/main.out __ez_ctx_err=$EXITZERO_SYS/main.err
typeset -g __ez_ctx_exit=$(<$EXITZERO_SYS/main.exit) __ez_ctx_status=$(<$EXITZERO_SYS/main.status)
typeset -g __ez_ctx_work=$EXITZERO_WORK __ez_ctx_state=$EXITZERO_SYS/state
typeset -g __ez_ctx_mocks=$EXITZERO_SYS/mocks.log __ez_ctx_name="your script"
typeset -g __ez_runs=0
typeset -g __ez_script=$EXITZERO_SYS/script.$EXITZERO_EXT

# ── Reporting ─────────────────────────────────────────────────────────────────────────────

__ez_report() {   # passed(true|false) label message [internal]
  local internal=${4:-false}
  /usr/bin/jq -cn --argjson passed "$1" --arg label "$2" --arg message "$3" --argjson step "$__ez_step" \
    --argjson internal "$internal" \
    '{label: $label, passed: $passed, message: (if $message == "" then null else $message end),
      step: $step, internal: $internal}' >&3
  (( __ez_reported++ ))
}

__ez_pass() { __ez_report true "$label" "" }
__ez_fail() { __ez_report false "$label" "${message:-$1}" }
__ez_internal() { __ez_report false "${label:-$1}" "Broken level: $2" true }

# Pulls --label and --message out of the arguments. Sets label, message and rest (the caller's
# locals, by zsh's dynamic scoping).
__ez_opts() {
  rest=()
  while (( $# )); do
    case $1 in
      --label) label=$2; shift 2 ;;
      --message) message=$2; shift 2 ;;
      *) rest+=( "$1" ); shift ;;
    esac
  done
}

# Shortens long text for a message.
__ez_clip() { local t=$1; (( ${#t} > 400 )) && t="${t[1,400]}…"; print -rn -- "$t" }
__ez_show() { local t=$1; [[ -z $t ]] && { print -rn -- "(nothing)"; return }; __ez_clip "$t" }

__ez_finish() {
  (( __ez_reported )) || __ez_report false "check.zsh reported checks" "Broken level: no checks were reported." true
  return 0
}

step() {
  [[ $1 == <-> ]] || { __ez_internal "step" "step needs a number, got \"$1\""; return 0 }
  __ez_step=$1
}

# ── Runs ──────────────────────────────────────────────────────────────────────────────────

# Runs a command like the learner's own run, in a fresh copy of the level's files, with a time
# limit. Sets the check context to it.
__ez_fresh_run() {   # name stdin-text -- cmd…
  local name=$1 stdin_text=$2; shift 3
  (( __ez_runs++ ))
  local d=$EXITZERO_RUNS/$__ez_runs
  mkdir -p $d/work $d/home/tmp $d/home/.exitzero/state
  [[ -d $EXITZERO_SYS/fixture ]] && cp -R $EXITZERO_SYS/fixture/. $d/work/ 2>/dev/null
  print -rn -- $stdin_text > $d/stdin
  local -a envs=(
    PATH=$PATH HOME=$d/home TMPDIR=$d/home/tmp USER=$USER LOGNAME=$LOGNAME LANG=$LANG TERM=dumb
    SHELL=$EXITZERO_SHELL EXITZERO_RUN=$EXITZERO_RUN EXITZERO_MOCK_LOG=$d/home/.exitzero/mocks.log
    EXITZERO_STATE_DIR=$d/home/.exitzero/state
  )
  case $EXITZERO_SHELL_KIND in
    bash|bash3) envs+=( BASH_ENV=$EXITZERO_SYS/prelude.bash ) ;;
    zsh) envs+=( ZDOTDIR=$EXITZERO_SYS/zdot ) ;;
  esac
  if [[ -f $EXITZERO_SYS/setup.sh ]]; then
    ( cd $d/work && /usr/bin/env -i $envs /opt/homebrew/bin/bash $EXITZERO_SYS/setup.sh ) </dev/null >/dev/null 2>&1 3>&-
  fi
  ( cd $d/work && exec /usr/bin/perl -e 'setpgrp(0, 0); $SIG{INT} = $SIG{QUIT} = "DEFAULT"; exec @ARGV or die "exec: $!\n"' /usr/bin/env -i $envs "$@" ) \
    < $d/stdin > $d/out 2> $d/err 3>&- &
  local pid=$! deadline=$(( EPOCHREALTIME + ${EXITZERO_TIME_LIMIT:-10} )) timed_out=0
  while kill -0 $pid 2>/dev/null; do
    [[ ${$(/bin/ps -o stat= -p $pid 2>/dev/null)// /} == Z* ]] && break
    if (( EPOCHREALTIME > deadline )); then timed_out=1; kill -KILL -$pid $pid 2>/dev/null; break; fi
    sleep 0.02
  done
  wait $pid 2>/dev/null
  local code=$?
  kill -KILL -$pid 2>/dev/null
  __ez_ctx_out=$d/out __ez_ctx_err=$d/err __ez_ctx_work=$d/work __ez_ctx_state=$d/home/.exitzero/state
  __ez_ctx_mocks=$d/home/.exitzero/mocks.log __ez_ctx_name=$name
  if (( timed_out )); then __ez_ctx_status=timeout; __ez_ctx_exit=""; else __ez_ctx_status=ok; __ez_ctx_exit=$code; fi
  return 0
}

run_script() {
  local label="" message="" stdin_text="" ; local -a rest args
  __ez_opts "$@"
  set -- "${rest[@]}"
  while (( $# )); do
    case $1 in
      --stdin) stdin_text=$2; shift 2 ;;
      --args) shift; while (( $# )) && [[ $1 != -- ]]; do args+=( "$1" ); shift; done; (( $# )) && shift ;;
      *) __ez_internal "run_script" "run_script doesn't understand \"$1\""; return 0 ;;
    esac
  done
  local shown=${(j: :)${(q-)args}}
  __ez_fresh_run "your script${shown:+ run with $shown}" "$stdin_text" -- $EXITZERO_SHELL $__ez_script "${args[@]}"
  local argjson='[]'
  (( $#args )) && argjson=$(printf '%s\0' "${args[@]}" | /usr/bin/jq -Rs 'split("\u0000") | .[:-1]')
  /usr/bin/jq -cn --argjson args "$argjson" --arg status "$__ez_ctx_status" --arg exit "$__ez_ctx_exit" \
    '{kind: "run", args: $args, status: $status, exit: (if $exit == "" then null else ($exit | tonumber) end)}' >&3
}

badge() {
  [[ -n ${1-} ]] || { __ez_internal "badge" "badge needs a badge id"; return 0 }
  /usr/bin/jq -cn --arg id "$1" '{kind: "badge", id: $id}' >&3
}

use_main_run() {
  __ez_ctx_out=$EXITZERO_SYS/main.out __ez_ctx_err=$EXITZERO_SYS/main.err
  __ez_ctx_exit=$(<$EXITZERO_SYS/main.exit) __ez_ctx_status=$(<$EXITZERO_SYS/main.status)
  __ez_ctx_work=$EXITZERO_WORK __ez_ctx_state=$EXITZERO_SYS/state
  __ez_ctx_mocks=$EXITZERO_SYS/mocks.log __ez_ctx_name="your script"
}

# ── Exit status and output ────────────────────────────────────────────────────────────────

expect_exit() {
  local label="" message="" ; local -a rest
  __ez_opts "$@"
  [[ ${rest[1]-} == <-> ]] || { __ez_internal "expect_exit" "expect_exit needs a number"; return 0 }
  : ${label:="Exits with status ${rest[1]}"}
  if [[ $__ez_ctx_status == timeout ]]; then
    __ez_fail "$__ez_ctx_name didn't finish within the time limit."
  elif [[ $__ez_ctx_exit == ${rest[1]} ]]; then __ez_pass
  else __ez_fail "Expected exit status ${rest[1]}, but $__ez_ctx_name exited with ${__ez_ctx_exit:-no status}."
  fi
}

__ez_match_text() {   # mode actual expected → status
  local mode=$1 actual=$2 expected=$3
  case $mode in
    exact) [[ ${actual%$'\n'} == ${expected%$'\n'} ]] ;;
    line) (( ${${(f)actual}[(Ie)$expected]} )) ;;
    contains) [[ $actual == *"$expected"* ]] ;;
    regex) print -rn -- "$actual" | /usr/bin/grep -Eq -- "$expected" ;;
  esac
}

__ez_expect_stream() {   # stream-name file args…
  local stream=$1 file=$2; shift 2
  local label="" message="" mode=exact ; local -a rest
  __ez_opts "$@"
  case ${rest[1]-} in
    --exact|--line|--contains|--regex) mode=${rest[1]#--}; shift rest ;;
  esac
  (( $#rest == 1 )) || { __ez_internal "expect_$stream" "expect_$stream needs one text argument"; return 0 }
  local expected=${rest[1]} actual=$(<$file; print -n x); actual=${actual%x}
  local what=${${stream/stdout/output}/stderr/error output}
  case $mode in
    exact) : ${label:="Prints the right $what"} ;;
    line) : ${label:="Prints the line \"$(__ez_clip $expected)\""} ;;
    contains) : ${label:="The $what includes \"$(__ez_clip $expected)\""} ;;
    regex) : ${label:="The $what matches /$expected/"} ;;
  esac
  if __ez_match_text $mode "$actual" "$expected"; then __ez_pass
  else
    case $mode in
      exact) __ez_fail "Expected the $what to be:
$(__ez_show $expected)
but $__ez_ctx_name printed:
$(__ez_show $actual)" ;;
      *) __ez_fail "The $what of $__ez_ctx_name was:
$(__ez_show $actual)" ;;
    esac
  fi
}

expect_stdout() { __ez_expect_stream stdout $__ez_ctx_out "$@" }
expect_stderr() { __ez_expect_stream stderr $__ez_ctx_err "$@" }

expect_stderr_empty() {
  local label="" message="" ; local -a rest
  __ez_opts "$@"
  : ${label:="Prints no errors"}
  if [[ ! -s $__ez_ctx_err ]]; then __ez_pass
  else __ez_fail "$__ez_ctx_name printed this on stderr:
$(__ez_show "$(<$__ez_ctx_err)")"
  fi
}

# ── Files ─────────────────────────────────────────────────────────────────────────────────

# A path relative to the work folder being checked (absolute paths are refused: levels only
# look inside the sandbox).
__ez_path() {
  [[ $1 == /* ]] && return 1
  REPLY=$__ez_ctx_work/$1
}

expect_file() {
  local label="" message="" mode="" expected="" ; local -a rest
  __ez_opts "$@"
  local rel=${rest[1]-}
  [[ -n $rel ]] && __ez_path $rel || { __ez_internal "expect_file" "expect_file needs a relative path"; return 0 }
  local p=$REPLY
  case ${rest[2]-} in
    "") ;;
    --content|--contains|--regex) mode=${rest[2]#--}; expected=${rest[3]-} ;;
    *) __ez_internal "expect_file" "expect_file doesn't understand \"${rest[2]}\""; return 0 ;;
  esac
  if [[ -z $label ]]; then
    case $mode in
      "") label="$rel exists" ;;
      content) label="$rel has the right content" ;;
      contains) label="$rel contains \"$(__ez_clip $expected)\"" ;;
      regex) label="$rel matches /$expected/" ;;
    esac
  fi
  if [[ ! -e $p && ! -L $p ]]; then __ez_fail "There's no file called $rel."; return 0; fi
  if [[ -d $p ]]; then __ez_fail "$rel is a folder, not a file."; return 0; fi
  [[ -z $mode ]] && { __ez_pass; return 0 }
  local actual=$(<$p; print -n x); actual=${actual%x}
  local m=$mode; [[ $m == content ]] && m=exact
  if __ez_match_text $m "$actual" "$expected"; then __ez_pass
  else __ez_fail "$rel contains:
$(__ez_show $actual)"
  fi
}

expect_no_file() {
  local label="" message="" ; local -a rest
  __ez_opts "$@"
  __ez_path ${rest[1]-} || { __ez_internal "expect_no_file" "expect_no_file needs a relative path"; return 0 }
  : ${label:="${rest[1]} is gone"}
  if [[ ! -e $REPLY && ! -L $REPLY ]]; then __ez_pass; else __ez_fail "${rest[1]} is still there."; fi
}

expect_dir() {
  local label="" message="" ; local -a rest
  __ez_opts "$@"
  __ez_path ${rest[1]-} || { __ez_internal "expect_dir" "expect_dir needs a relative path"; return 0 }
  : ${label:="${rest[1]} is a folder"}
  if [[ -d $REPLY && ! -L $REPLY ]]; then __ez_pass
  elif [[ -e $REPLY ]]; then __ez_fail "${rest[1]} exists but isn't a folder."
  else __ez_fail "There's no folder called ${rest[1]}."
  fi
}

expect_mode() {
  local label="" message="" ; local -a rest st
  __ez_opts "$@"
  __ez_path ${rest[1]-} && [[ ${rest[2]-} == [0-7](#c3,4) ]] || { __ez_internal "expect_mode" "expect_mode needs a path and an octal mode"; return 0 }
  : ${label:="${rest[1]} has permissions ${rest[2]}"}
  zstat -L -A st +mode $REPLY 2>/dev/null || { __ez_fail "There's no file called ${rest[1]}."; return 0 }
  local actual=$(( [##8] st[1] & 8#7777 ))
  if (( 8#$actual == 8#${rest[2]} )); then __ez_pass
  else __ez_fail "${rest[1]} has permissions $actual, not ${rest[2]}."
  fi
}

# The work folder as a sorted listing: one path per line, folders ending in /.
__ez_listing() {
  local dir=$1 p
  for p in $dir/**/*(DN); do
    if [[ -d $p && ! -L $p ]]; then print -r -- ${p#$dir/}/; else print -r -- ${p#$dir/}; fi
  done | LC_ALL=C sort
}

expect_tree() {
  local label="" message="" ; local -a rest
  __ez_opts "$@"
  (( $#rest == 1 )) || { __ez_internal "expect_tree" "expect_tree needs one listing"; return 0 }
  : ${label:="The folder holds exactly the right files"}
  local want=$(print -r -- ${(F)${(f)rest[1]}## #} | /usr/bin/grep -v '^$' | LC_ALL=C sort)
  local have=$(__ez_listing $__ez_ctx_work)
  if [[ $want == $have ]]; then __ez_pass; return 0; fi
  local -a missing extra
  local -a w=( ${(f)want} ) h=( ${(f)have} )
  missing=( ${w:|h} ); extra=( ${h:|w} )
  __ez_fail "The folder doesn't match.${missing:+
Missing: ${(j:, :)missing}}${extra:+
Not expected: ${(j:, :)extra}}"
}

expect_unchanged() {
  local label="" message="" ; local -a rest
  __ez_opts "$@"
  local rel=${rest[1]-}
  __ez_path $rel || { __ez_internal "expect_unchanged" "expect_unchanged needs a relative path"; return 0 }
  local p=$REPLY
  : ${label:="$rel is left untouched"}
  local before=$(/usr/bin/jq -r --arg p $rel '.[] | select(.path == $p) | .hash // ""' $EXITZERO_SYS/tree_before.json)
  [[ -n $before ]] || { __ez_internal "expect_unchanged" "$rel wasn't a file before the script ran"; return 0 }
  if [[ ! -f $p ]]; then __ez_fail "$rel was removed."; return 0; fi
  if [[ $(/sbin/md5 -q -- $p) == $before ]]; then __ez_pass; else __ez_fail "$rel was changed."; fi
}

# ── Final state ───────────────────────────────────────────────────────────────────────────

__ez_state_ready() {   # name-of-helper
  if [[ ! -f $__ez_ctx_state/vars ]]; then
    __ez_fail "There's no final state to check: the script replaced the EXIT trap, or it was stopped before it finished."
    return 1
  fi
}

expect_var() {
  local label="" message="" want_unset=0 array=0 ; local -a rest
  __ez_opts "$@"
  local -a r2; for a in $rest; do
    case $a in --unset) want_unset=1 ;; --array) array=1 ;; *) r2+=( "$a" ) ;; esac
  done
  local name=${r2[1]-}
  [[ $name == [A-Za-z_][A-Za-z0-9_]# ]] || { __ez_internal "expect_var" "expect_var needs a variable name"; return 0 }
  if (( want_unset )); then : ${label:="\$$name is not set"}
  elif (( $#r2 > 1 )); then : ${label:="\$$name is \"$(__ez_clip ${r2[2]})\""}
  else : ${label:="\$$name is set"}; fi
  __ez_state_ready || return 0
  # Read the value back with the same shell that wrote it.
  local getter
  if (( array )); then getter='printf "%s" "${'$name'[*]}"'; else getter='printf "%s" "${'$name'}"'; fi
  local isset value
  isset=$($EXITZERO_SHELL -c "source \"\$1\" 2>/dev/null; [ -n \"\${$name+x}\" ] && printf y" _ $__ez_ctx_state/vars </dev/null 2>/dev/null 3>&-)
  value=$($EXITZERO_SHELL -c "source \"\$1\" 2>/dev/null; IFS=' '; $getter" _ $__ez_ctx_state/vars </dev/null 2>/dev/null 3>&-)
  if (( want_unset )); then
    [[ -z $isset ]] && __ez_pass || __ez_fail "\$$name is still set (to \"$(__ez_clip $value)\")."
  elif [[ -z $isset ]]; then __ez_fail "\$$name isn't set when the script ends."
  elif (( $#r2 > 1 )) && [[ $value != ${r2[2]} ]]; then __ez_fail "\$$name is \"$(__ez_clip $value)\", not \"$(__ez_clip ${r2[2]})\"."
  else __ez_pass
  fi
}

expect_pwd() {
  local label="" message="" ; local -a rest
  __ez_opts "$@"
  (( $#rest == 1 )) || { __ez_internal "expect_pwd" "expect_pwd needs a folder (relative to the start, . for the start)"; return 0 }
  local want=${rest[1]%/}
  : ${label:="Ends in ${want/#./the starting folder}"}
  __ez_state_ready || return 0
  local have=$(<$__ez_ctx_state/pwd)
  local base=${__ez_ctx_work:A}
  local expected=$base; [[ $want != . ]] && expected=$base/$want
  if [[ ${have:A} == ${expected:A} ]]; then __ez_pass
  elif [[ $have == $base/* ]]; then __ez_fail "The script ended in ${have#$base/}, not $want."
  elif [[ $have == $base ]]; then __ez_fail "The script ended in the starting folder, not $want."
  else __ez_fail "The script ended in $have, outside the starting folder."
  fi
}

expect_function() {
  local label="" message="" ; local -a rest
  __ez_opts "$@"
  local name=${rest[1]-}
  [[ -n $name ]] || { __ez_internal "expect_function" "expect_function needs a name"; return 0 }
  : ${label:="Defines a function called $name"}
  __ez_state_ready || return 0
  if $EXITZERO_SHELL -c "source \"\$1\" 2>/dev/null; typeset -f $name >/dev/null" _ $__ez_ctx_state/functions </dev/null >/dev/null 2>&1 3>&-; then
    __ez_pass
  else __ez_fail "There's no function called $name when the script ends."
  fi
}

call_function() {
  local label="" message="" ; local -a rest args
  __ez_opts "$@"
  local name=${rest[1]-} want_out="" want_status="" have_out=0
  [[ -n $name ]] || { __ez_internal "call_function" "call_function needs a function name"; return 0 }
  shift rest
  while (( $#rest )); do
    case ${rest[1]} in
      --stdout) want_out=${rest[2]-}; have_out=1; shift 2 rest ;;
      --status) want_status=${rest[2]-}; shift 2 rest ;;
      *) args+=( "${rest[1]}" ); shift rest ;;
    esac
  done
  local shown="$name${args:+ ${(j: :)${(q-)args}}}"
  : ${label:="$shown works"}
  # Source the script with no arguments, then call the function with ARGS.
  __ez_fresh_run "$shown" "" -- $EXITZERO_SHELL -c '__ez_s=$1; __ez_f=$2; shift 2; __ez_a=("$@"); set --
    . "$__ez_s"; "$__ez_f" "${__ez_a[@]}"' _ $__ez_script $name "${args[@]}"
  local out=$(<$__ez_ctx_out; print -n x); out=${out%x}
  if [[ $__ez_ctx_status == timeout ]]; then __ez_fail "$shown didn't finish within the time limit."
  elif [[ -n $want_status && $__ez_ctx_exit != $want_status ]]; then
    __ez_fail "$shown returned status $__ez_ctx_exit, not $want_status."
  elif (( have_out )) && [[ ${out%$'\n'} != ${want_out%$'\n'} ]]; then
    __ez_fail "$shown printed:
$(__ez_show $out)
but it should print:
$(__ez_show $want_out)"
  else __ez_pass
  fi
}

# ── The code itself ───────────────────────────────────────────────────────────────────────

# The learner's code as words, the way zsh's own parser splits it: comments dropped, quoted
# strings kept whole (so a word inside quotes isn't "used"), but the code inside $(…), `…`,
# <(…) and >(…) opened up wherever it appears, even inside double quotes or an assignment.
# Sets reply to pairs: word, and its last path part when it has one (else "").
__ez_tokens() {
  local code=$(<$__ez_script)
  local -a todo=( ${(Z+Cn+)code} ) out bodies
  local t
  while (( $#todo )); do
    t=${todo[1]}; shift todo
    out+=( "$t" "${${t:#*/*}:+}" )
    [[ $t == */* ]] && out[-1]=${t:t}
    [[ $t == "'"* ]] && continue   # single-quoted: plain text
    __ez_subst_bodies "$t"
    local b; for b in "${bodies[@]}"; do todo=( ${(Z+Cn+)b} "${todo[@]}" ); done
  done
  reply=( "${out[@]}" )
}

# The bodies of $(…), <(…), >(…) and `…` in a word (outermost only; nested ones are found when
# the body is split in turn). Sets the caller's bodies.
__ez_subst_bodies() {
  local w=$1 c body
  local -i i=1 n=${#1} depth start
  bodies=()
  while (( i <= n )); do
    c=${w[i]}
    if [[ $c == '`' ]]; then
      start=$(( i + 1 )); (( i++ ))
      while (( i <= n )) && [[ ${w[i]} != '`' ]]; do (( i++ )); done
      bodies+=( "${w[start,i-1]}" )
    elif [[ ${w[i,i+1]} == ('$('|'<('|'>(') && ${w[i,i+2]} != '$((' ]]; then
      start=$(( i + 2 )); depth=1; (( i += 2 ))
      while (( i <= n && depth > 0 )); do
        [[ ${w[i]} == '(' ]] && (( depth++ ))
        [[ ${w[i]} == ')' ]] && (( depth-- ))
        (( i++ ))
      done
      bodies+=( "${w[start,i-2]}" )
      continue
    fi
    (( i++ ))
  done
}

# Whether the words appear one after another (a word may also match by its last path part,
# so /usr/bin/grep counts as grep).
__ez_uses() {
  __ez_tokens
  local -a toks=( "${reply[@]}" ) words=( "$@" )
  local -i n=$(( $#toks / 2 )) i j
  local tok base
  for (( i = 0; i + $#words <= n; i++ )); do
    for (( j = 0; j < $#words; j++ )); do
      tok=${toks[2*(i+j)+1]} base=${toks[2*(i+j)+2]}
      [[ $tok == "${words[j+1]}" || ( -n $base && $base == "${words[j+1]}" ) ]] || continue 2
    done
    return 0
  done
  return 1
}

expect_used() {
  local label="" message="" ; local -a rest
  __ez_opts "$@"
  (( $#rest )) || { __ez_internal "expect_used" "expect_used needs at least one word"; return 0 }
  : ${label:="Uses ${(j: :)rest}"}
  if __ez_uses "${rest[@]}"; then __ez_pass; else __ez_fail "Your code doesn't use ${(j: :)rest} yet."; fi
}

expect_not_used() {
  local label="" message="" ; local -a rest
  __ez_opts "$@"
  (( $#rest )) || { __ez_internal "expect_not_used" "expect_not_used needs at least one word"; return 0 }
  : ${label:="Doesn't use ${(j: :)rest}"}
  if __ez_uses "${rest[@]}"; then __ez_fail "Your code uses ${(j: :)rest}; this level asks you to do without it."; else __ez_pass; fi
}

expect_history() {
  local label="" message="" ; local -a rest
  __ez_opts "$@"
  (( $#rest == 1 )) || { __ez_internal "expect_history" "expect_history needs one pattern"; return 0 }
  : ${label:="You typed a command like ${rest[1]}"}
  local hist=$EXITZERO_SYS/history
  [[ -f $hist ]] || { __ez_internal "expect_history" "this run has no command history (expect_history is for terminal levels)"; return 0 }
  local line
  for line in ${(f)"$(<$hist)"}; do
    [[ $line == ${~rest[1]} ]] && { __ez_pass; return 0 }
  done
  __ez_fail "None of the commands you typed matches ${rest[1]}."
}

expect_mock_called() {
  local label="" message="" ; local -a rest
  __ez_opts "$@"
  (( $#rest )) || { __ez_internal "expect_mock_called" "expect_mock_called needs a command name"; return 0 }
  local cmd=${rest[1]}; shift rest
  : ${label:="Runs $cmd${rest:+ with ${(j: :)rest}}"}
  if [[ ! -s $__ez_ctx_mocks ]]; then __ez_fail "$cmd was never run."; return 0; fi
  local want='[]'
  (( $#rest )) && want=$(printf '%s\0' "${rest[@]}" | /usr/bin/jq -Rs 'split("\u0000") | .[:-1]')
  if /usr/bin/jq -se --arg c $cmd --argjson w $want 'any(.[]; .cmd == $c and (.args as $a | $w | all(. as $x | $a | index([$x]) != null)))' \
       $__ez_ctx_mocks >/dev/null 2>&1; then
    __ez_pass
  elif /usr/bin/jq -se --arg c $cmd 'any(.[]; .cmd == $c)' $__ez_ctx_mocks >/dev/null 2>&1; then
    __ez_fail "$cmd ran, but not with ${(j: :)rest}."
  else __ez_fail "$cmd was never run."
  fi
}

expect_shellcheck_clean() {
  local label="" message="" allow="" ; local -a rest
  __ez_opts "$@"
  [[ ${rest[1]-} == --allow ]] && allow=${rest[2]-}
  : ${label:="ShellCheck finds no problems"}
  [[ $EXITZERO_SHELL_KIND == zsh ]] && { __ez_internal "expect_shellcheck_clean" "ShellCheck doesn't understand zsh"; return 0 }
  local sc=/opt/homebrew/bin/shellcheck
  [[ -x $sc ]] || { __ez_internal "expect_shellcheck_clean" "ShellCheck isn't installed at $sc"; return 0 }
  local -a opts=( --shell=bash --format=gcc )
  [[ -n $allow ]] && opts+=( --exclude=$allow )
  local report
  report=$($sc $opts $__ez_script 2>&1 3>&-)
  if [[ -z $report ]]; then __ez_pass
  else __ez_fail "ShellCheck says:
$(__ez_show ${report//$__ez_script:/Line })"
  fi
}

check_that() {
  local label="" message="" ; local -a rest
  __ez_opts "$@"
  [[ -n $label ]] || { __ez_internal "check_that" "check_that needs --label"; return 0 }
  (( $#rest )) || { __ez_internal "check_that" "check_that needs a command"; return 0 }
  if ( cd $__ez_ctx_work && "${rest[@]}" ) </dev/null >/dev/null 2>&1 3>&-; then __ez_pass
  else __ez_fail "This check didn't pass."
  fi
}
