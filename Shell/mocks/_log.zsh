# Shared by the mocks: records one call (command name and arguments) as a JSON line in
# $EXITZERO_MOCK_LOG, which checks read with expect_mock_called.
__mock_log() {   # name args…
  local name=$1; shift
  [[ -n ${EXITZERO_MOCK_LOG-} ]] || return 0
  printf '%s\0' "$@" | /usr/bin/jq -cRs --arg cmd $name '{cmd: $cmd, args: (split("\u0000") | .[:-1])}' \
    >> $EXITZERO_MOCK_LOG 2>/dev/null
}
__mock_store=${HOME:-/tmp}/.exitzero
