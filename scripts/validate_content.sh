#!/bin/zsh
# Checks every leg and level under Content/. Run it after adding or changing levels.
#
#   scripts/validate_content.sh              everything
#   scripts/validate_content.sh echo-echo    only levels whose id or folder contains this
#
# Legs:      leg.json has id (matching the folder number), name, skills, concepts, map_position
#            and briefing; a leg with levels also has a postcard {title, place, text} (STORY.md).
# Levels:    level.json has id (unique), title, type, miles; a known type and shell; `unlocks`
#            points at real levels; the files the type needs exist.
#            Script-type levels: the solution passes every check with none internal, and the
#            starter does NOT pass (otherwise the level is free) and has no internal checks.
#            `"portable": true`: the solution also passes under Bash 3.2.
#            Bash solutions are ShellCheck-clean, except codes listed in `shellcheck_allow`.
#            Terminal levels: solution.sh is the commands to type, one per line (run as a script,
#            and given to the checks as the history); starter.sh is usually empty.
#            Long Haul: two or more steps, and check.zsh has a `step N` for each.
#            Quiz levels: every question has a prompt, two or more choices and a valid answer;
#            Predict questions have code, which is run in the level's shell, and what it prints
#            must match the right choice and no other ("match_output": false skips this,
#            "run": false skips running).
#            `"files": "glovebox"`: the level runs in a copy of the whole drive.
#            `"data_bank": ["name.csv"]`: files/name.csv is identical to Content/data-bank/name.csv.
#            `"glovebox": true`: every file under files/ is identical to the same file in a
#            freshly generated glovebox drive.
# Campfire:  review.json cards have unique ids, belong to a level in the leg and have a known
#            type; fill cards have one ___ blank and parse (`bash -n` / `zsh -n`: parse only,
#            nothing runs) with each accepted answer filled in.
# Glovebox:  Content/glovebox is exactly what scripts/make_glovebox.swift generates.
#
# All code runs through Shell/runner.zsh, in the sandbox. If the sandbox is unavailable the
# validator stops: it never runs level code any other way.
emulate -L zsh
setopt extendedglob nonomatch pipefail
cd "${0:A:h}/.."
root=$PWD
filter=${1-}
content=${EXITZERO_CONTENT:-Content}   # another folder only to test the validator itself
JQ=/usr/bin/jq
export DEVELOPER_DIR=/Applications/Xcode-beta.app/Contents/Developer

tmp=$(mktemp -d "${TMPDIR:-/tmp}/exitzero-validate.XXXXXX")
trap '/bin/rm -rf -- "$tmp"' EXIT

typeset -i problems=0 levels_checked=0
problem() { print -r -- "  ✗ $*"; (( problems++ )) }
ok() { print -r -- "  ✓ $*" }

level_types=(briefing script terminal predict breakdown finder_translate garage long_haul)
quiz_types=(briefing predict)
shells=(bash bash3 zsh)

# Runs one job through the runner; sets REPLY to the result file's path. Stops everything if
# the sandbox is unavailable.
run_job() {   # job-json-text
  local d=$(mktemp -d $tmp/job.XXXXXX)
  print -r -- $1 > $d/job.json
  zsh $root/Shell/runner.zsh $d/job.json $d/result.json
  if [[ $($JQ -r .status $d/result.json 2>/dev/null) == sandbox_unavailable ]]; then
    print -r -- "✗ The sandbox is unavailable: $($JQ -r .message $d/result.json) Stopping; no code was run."
    exit 2
  fi
  REPLY=$d/result.json
}

# ── The glovebox drive ────────────────────────────────────────────────────────────────────
print "Glovebox drive"
glovebox=$tmp/glovebox
if swift scripts/make_glovebox.swift $glovebox >/dev/null 2>$tmp/glovebox.err; then
  if [[ ! -d $content/glovebox ]]; then
    problem "$content/glovebox is missing (run swift scripts/make_glovebox.swift)"
  elif diff -rq $content/glovebox $glovebox >$tmp/glovebox.diff 2>&1; then
    ok "$content/glovebox matches the generator"
  else
    problem "$content/glovebox differs from the generator:"; sed 's/^/      /' $tmp/glovebox.diff | head -10
  fi
else
  problem "make_glovebox.swift failed: $(head -5 $tmp/glovebox.err)"
  glovebox=""
fi

# ── Collect level ids first (for unlocks) ─────────────────────────────────────────────────
typeset -A level_folder
for json in $content/leg-*/*/level.json(N); do
  id=$($JQ -r '.id // empty' $json 2>/dev/null)
  [[ -n $id ]] || continue
  if [[ -n ${level_folder[$id]-} ]]; then
    print -r -- "✗ Two levels share the id $id: ${level_folder[$id]} and ${json:h}"; (( problems++ ))
  fi
  level_folder[$id]=${json:h}
done

# ── Legs and levels ───────────────────────────────────────────────────────────────────────
for leg in $content/leg-*(N/); do
  json=$leg/leg.json
  levels=( $leg/*/level.json(N:h) )
  if [[ -n $filter ]]; then
    levels=( ${(M)levels:#*$filter*} $( for l in $leg/*/level.json(N); do
      [[ $($JQ -r .id $l) == *$filter* ]] && print -r -- ${l:h}; done ) )
    levels=( ${(u)levels} )
    (( $#levels )) || continue
  fi
  print -r -- "${leg:t}"
  if ! $JQ -e 'type == "object"' $json >/dev/null 2>&1; then problem "leg.json is missing or isn't valid JSON"; continue; fi
  for key in id name skills concepts map_position briefing; do
    $JQ -e --arg k $key 'has($k) and .[$k] != ""' $json >/dev/null || problem "leg.json has no \"$key\""
  done
  [[ $($JQ -r .id $json) == $(( 10#${${leg:t}[5,6]} )) ]] || problem "leg.json id doesn't match the folder number"
  if (( $#levels )) && ! $JQ -e '.postcard | (.title and .place and .text)' $json >/dev/null 2>&1; then
    problem "a leg with levels needs a postcard with title, place and text"
  fi

  for folder in $levels; do
    (( levels_checked++ ))
    lj=$folder/level.json
    print -r -- "  ${folder:t}"
    if ! $JQ -e 'type == "object"' $lj >/dev/null 2>&1; then problem "level.json isn't valid JSON"; continue; fi
    id=$($JQ -r '.id // ""' $lj); type=$($JQ -r '.type // ""' $lj); shell=$($JQ -r '.shell // "bash"' $lj)
    for key in id title type miles; do
      $JQ -e --arg k $key 'has($k)' $lj >/dev/null || problem "level.json has no \"$key\""
    done
    (( ${level_types[(Ie)$type]} )) || { problem "unknown type \"$type\""; continue }
    (( ${shells[(Ie)$shell]} )) || { problem "unknown shell \"$shell\""; continue }
    for target in ${(f)"$($JQ -r '(.unlocks // [])[]' $lj)"}; do
      [[ -n ${level_folder[$target]-} ]] || problem "unlocks \"$target\", which isn't a level"
    done
    [[ -f $folder/lesson.md ]] || problem "lesson.md is missing"
    ext=sh; [[ $shell == zsh ]] && ext=zsh

    # Quizzes.
    if (( ${quiz_types[(Ie)$type]} )); then
      $JQ -e '(.quiz | type == "array" and length > 0)' $lj >/dev/null 2>&1 || { problem "needs a \"quiz\" list"; continue }
      count=$($JQ '.quiz | length' $lj)
      for (( q = 0; q < count; q++ )); do
        $JQ -e --argjson q $q '.quiz[$q] | (.prompt | type == "string" and length > 0)
            and (.choices | type == "array" and length >= 2)
            and (.answer | type == "number") and (.answer >= 0) and (.answer < (.choices | length))' $lj >/dev/null \
          || { problem "question $(( q + 1 )): needs a prompt, two or more choices and a valid 0-based answer"; continue }
        [[ $type == predict ]] || continue
        code=$($JQ -r --argjson q $q '.quiz[$q].code // empty' $lj)
        [[ -n $code ]] || { problem "question $(( q + 1 )): a Predict question needs code"; continue }
        [[ $($JQ -r --argjson q $q '.quiz[$q].run' $lj) == false ]] && continue
        run_job "$($JQ -n --arg s $shell --arg c $code '{shell: $s, code: $c, time_limit: 10}')"; result=$REPLY
        [[ $($JQ -r .status $result) == ok ]] || { problem "question $(( q + 1 )): the code didn't finish ($($JQ -r .status $result))"; continue }
        [[ $($JQ -r --argjson q $q '.quiz[$q].match_output' $lj) == false ]] && { ok "question $(( q + 1 )) runs"; continue }
        verdict=$($JQ -r --argjson q $q --slurpfile r $result '
          def trim: sub("\n$"; "");
          ($r[0].stdout | trim) as $out | .quiz[$q] as $x
          | [$x.choices | to_entries[] | select((.value | trim) == $out) | .key] as $hits
          | if $hits == [$x.answer] then "ok"
            elif ($hits | length) == 0 then "no choice matches what \($r[0].stdout | @json) printed"
            else "printed \($r[0].stdout | @json), which matches choice(s) \($hits | map(. + 1)) instead of only choice \($x.answer + 1)" end' $lj)
        if [[ $verdict == ok ]]; then ok "question $(( q + 1 )): the real shell agrees"
        else problem "question $(( q + 1 )): $verdict"; fi
      done
      continue
    fi

    if [[ $type == finder_translate ]]; then
      $JQ -e '.finder | (.folder | type == "string") and (.steps | length > 0)
          and all(.steps[]; .action | IN("select","new_folder","move","copy","rename","trash","duplicate","open"))' $lj >/dev/null 2>&1 \
        || problem "a finder_translate level needs a \"finder\" object with a folder and known steps"
    fi
    if [[ $type == breakdown ]]; then
      grep -q . $folder/starter.$ext 2>/dev/null || problem "a breakdown level's starter is the broken script, so it can't be empty"
    fi

    if [[ $type == garage ]]; then
      $JQ -e '.garage | (.tool | type == "string") and ((.goals // []) | length > 0)' $lj >/dev/null 2>&1 \
        || problem "a garage level needs a \"garage\" object with a tool and goals"
    fi

    # Script-type levels.
    missing=0
    for f in starter.$ext solution.$ext check.zsh; do
      [[ -f $folder/$f ]] || { problem "$f is missing"; missing=1 }
    done
    (( missing )) && continue

    if [[ $type == long_haul ]]; then
      steps=$($JQ '(.steps // []) | length' $lj)
      (( steps >= 2 )) || problem "a long_haul level needs two or more steps"
      for (( s = 1; s <= steps; s++ )); do
        grep -Eq "^[[:space:]]*step[[:space:]]+$s([[:space:]]|$)" $folder/check.zsh || problem "check.zsh has no \"step $s\""
      done
    fi

    files_arg=""
    [[ -d $folder/files ]] && files_arg=${folder:A}/files
    case $($JQ -r '.files // ""' $lj) in
      glovebox) files_arg=${content:A}/glovebox ;;
      "") ;;
      *) problem "\"files\" can only be \"glovebox\"" ;;
    esac
    make_job() {   # code-file shell
      $JQ -n --rawfile c $1 --arg s $2 --rawfile k $folder/check.zsh --arg f "$files_arg" \
        --arg setup "$([[ -f $folder/setup.sh ]] && cat $folder/setup.sh)" \
        --slurpfile l $lj '{shell: $s, code: $c, checks: $k, args: ($l[0].args // []), stdin: ($l[0].stdin // ""),
          time_limit: ($l[0].time_limit // 10)}
          + (if $l[0].type == "terminal" then {history: ($c | split("\n") | map(select(test("\\S"))))} else {} end)
          + (if $f == "" then {} else {files: $f} end) + (if $setup == "" then {} else {setup: $setup} end)'
    }
    describe_fails() {   # result
      $JQ -r '.checks[] | select((.passed | not) or .internal) | "      \(if .internal then "[internal] " else "" end)\(.label): \(.message // "" | gsub("\n"; " ") | .[0:160])"' $1
    }

    run_job "$(make_job $folder/solution.$ext $shell)"; result=$REPLY
    if [[ $($JQ -r .passed $result) == true ]]; then ok "solution passes ($($JQ '.checks | length' $result) checks)"
    else problem "solution doesn't pass:"; describe_fails $result; fi

    run_job "$(make_job $folder/starter.$ext $shell)"; result=$REPLY
    if [[ $($JQ -r .passed $result) == true ]]; then problem "the starter already passes"
    elif $JQ -e 'any(.checks[]; .internal)' $result >/dev/null; then problem "the starter hits internal check errors:"; describe_fails $result
    else ok "starter doesn't pass"; fi

    if [[ $($JQ -r '.portable // false' $lj) == true ]]; then
      run_job "$(make_job $folder/solution.$ext bash3)"; result=$REPLY
      if [[ $($JQ -r .passed $result) == true ]]; then ok "solution also passes in Bash 3.2"
      else problem "portable, but the solution fails in Bash 3.2:"; describe_fails $result; fi
    fi

    if [[ $shell != zsh ]]; then
      allow=$($JQ -r '(.shellcheck_allow // []) | join(",")' $lj)
      sc_opts=(--shell=bash --format=gcc); [[ -n $allow ]] && sc_opts+=(--exclude=$allow)
      # ShellCheck only reads the file; nothing in it runs.
      if report=$(/opt/homebrew/bin/shellcheck $sc_opts $folder/solution.$ext 2>&1); then ok "solution is ShellCheck-clean"
      else problem "ShellCheck: ${report//$folder\//}"; fi
    fi

    for name in ${(f)"$($JQ -r '(.data_bank // [])[]' $lj)"}; do
      if [[ ! -f $content/data-bank/$name ]]; then problem "data_bank lists $name, which isn't in $content/data-bank"
      elif cmp -s $folder/files/$name $content/data-bank/$name; then ok "files/$name matches the data bank"
      else problem "files/$name differs from $content/data-bank/$name (or is missing)"; fi
    done

    if [[ $($JQ -r '.glovebox // false' $lj) == true ]]; then
      if [[ ! -d $folder/files ]]; then problem "\"glovebox\": true but there's no files/ folder"
      elif [[ -z $glovebox ]]; then problem "can't compare files/ with the glovebox: the generator failed"
      else
        drift=0
        for f in $folder/files/**/*(D.N); do
          rel=${f#$folder/files/}
          cmp -s $f $glovebox/$rel || { problem "files/$rel differs from the glovebox drive (or isn't in it)"; drift=1 }
        done
        (( drift )) || ok "files/ matches the glovebox drive"
      fi
    fi
  done

  # Campfire cards.
  if [[ -f $leg/review.json ]]; then
    rj=$leg/review.json
    $JQ -e '.cards | type == "array"' $rj >/dev/null 2>&1 || { problem "review.json needs a \"cards\" list"; continue }
    ids=( ${(f)"$($JQ -r '.cards[].id' $rj)"} )
    unique_ids=( ${(u)ids} )
    (( $#ids == $#unique_ids )) || problem "review.json has repeated card ids"
    count=$($JQ '.cards | length' $rj)
    for (( c = 0; c < count; c++ )); do
      cid=$($JQ -r --argjson c $c '.cards[$c].id' $rj)
      lvl=$($JQ -r --argjson c $c '.cards[$c].level' $rj)
      [[ ${level_folder[$lvl]-} == $leg/* ]] || problem "card $cid: level \"$lvl\" isn't in this leg"
      ctype=$($JQ -r --argjson c $c '.cards[$c].type' $rj)
      case $ctype in
        concept) $JQ -e --argjson c $c '.cards[$c] | (.choices | length >= 2) and (.answer >= 0) and (.answer < (.choices | length))' $rj >/dev/null \
                   || problem "card $cid: needs two or more choices and a valid answer" ;;
        which_tool) $JQ -e --argjson c $c '.cards[$c] | (.answer | type == "string")
                       and ((.options // ["grep","sed","awk","cut","sort","find","xargs","tr"]) | index([.[]]) != null)' $rj >/dev/null \
                   || problem "card $cid: needs an answer from its options" ;;
        fill)
          ccode=$($JQ -r --argjson c $c '.cards[$c].code // ""' $rj)
          [[ ${#${(s:___:)ccode}} -le 2 && $ccode == *___* && $ccode != *___*___* ]] || { problem "card $cid: needs code with exactly one ___"; continue }
          cshell=$($JQ -r --argjson c $c '.cards[$c].shell // "bash"' $rj)
          parser=/opt/homebrew/bin/bash; [[ $cshell == zsh ]] && parser=/bin/zsh; [[ $cshell == bash3 ]] && parser=/bin/bash
          for ans in ${(f)"$($JQ -r --argjson c $c '.cards[$c].answers[]' $rj)"}; do
            # -n parses without running anything.
            print -r -- ${ccode/___/$ans} | $parser -n 2>/dev/null || problem "card $cid: doesn't parse with \"$ans\" filled in"
          done ;;
        *) problem "card $cid: unknown type \"$ctype\" (use concept, fill or which_tool)" ;;
      esac
    done
  fi
done

print
if (( problems )); then
  print "✗ $problems problem(s) in $levels_checked level(s)."
  exit 1
fi
jobs=( $tmp/job.*(N/) )
print "✓ All good: $levels_checked level(s) checked, $#jobs run(s) in the sandbox."
