# Exit Zero prelude for Bash (5 and 3.2). The runner points BASH_ENV here, so Bash reads it
# before the learner's script. It installs an EXIT trap that writes the shell's final state
# (variables, functions, aliases, options, working folder) into $EXITZERO_STATE_DIR, and turns
# on xtrace when the run asks for a trace. Only the top-level shell does this: nested shells
# see EXITZERO_TOP and BASH_ENV is cleared, so the learner's own scripts run plainly.
if [ -z "${EXITZERO_TOP-}" ]; then
  EXITZERO_TOP=$$
  unset BASH_ENV
  __exitzero_dump() {
    local __ez_dir="${EXITZERO_STATE_DIR-}"
    [ -n "$__ez_dir" ] || return 0
    {
      declare -p > "$__ez_dir/vars"
      declare -f > "$__ez_dir/functions"
      alias > "$__ez_dir/aliases"
      { set -o; shopt; } > "$__ez_dir/options"
      printf '%s' "$PWD" > "$__ez_dir/pwd"
      printf '%s' "${__ez_status-}" > "$__ez_dir/status"
    } 2>/dev/null
  }
  trap '{ __ez_status=$?; set +x; } 2>/dev/null; __exitzero_dump' EXIT
  if [ -n "${EXITZERO_TRACE-}" ]; then
    PS4=$'\x1f+ '
    set -x
  fi
fi
