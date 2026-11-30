# Exit Zero prelude for zsh. The runner sets ZDOTDIR to a folder whose .zshenv sources this,
# so zsh reads it before the learner's script. Same job as prelude.bash: an EXIT trap that
# writes the final state into $EXITZERO_STATE_DIR, and xtrace when a trace was asked for.
# Afterwards ZDOTDIR points at the fake HOME, and that folder's own .zshenv (if a level put one
# there) is read too, so nested zsh shells behave like a normal user's.
if [[ -z ${EXITZERO_TOP-} ]]; then
  EXITZERO_TOP=$$
  ZDOTDIR=$HOME
  __exitzero_dump() {
    emulate -L zsh
    setopt extendedglob
    local __ez_dir=${EXITZERO_STATE_DIR-}
    [[ -n $__ez_dir ]] || return 0
    {
      typeset -p ${(k)parameters[(R)^*(special|local)*]} > $__ez_dir/vars
      typeset -f > $__ez_dir/functions
      alias > $__ez_dir/aliases
      setopt > $__ez_dir/options
      print -rn -- $PWD > $__ez_dir/pwd
      print -rn -- ${__ez_status-} > $__ez_dir/status
    } 2>/dev/null
  }
  trap '{ __ez_status=$?; set +x; } 2>/dev/null; __exitzero_dump' EXIT
  [[ -r $HOME/.zshenv ]] && source $HOME/.zshenv
  if [[ -n ${EXITZERO_TRACE-} ]]; then
    PS4=$'\x1f''+%N:%i> '
    set -x
  fi
fi
