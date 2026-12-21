# Helpers for Edge gate check scripts. A pack's check script sources this file from $EDGE_GATE_LIB.
# shellcheck shell=bash
set -euo pipefail

CRIBL_HOST=http://127.0.0.1:9420
AUTH="$RUNNER_TEMP/edge-authorization"
INPUTS="$RUNNER_TEMP/edge-inputs.json"
PACK_ID=$(jq -er '.name | strings | select(test("\\A[a-z0-9][a-z0-9_-]*\\z"))' package.json)

api() { curl -fsS --noproxy '*' --header "@$AUTH" "$@"; }

# enable_source SOURCE: turn on one installed Source.
enable_source() {
  jq -ec --arg id "$1" '.items[] | select(.id == $id) | del(.criblSourceProvenance) | .disabled = false' "$INPUTS" |
    api --max-time 20 --request PATCH --header 'Content-Type: application/json' --data-binary @- \
      --output /dev/null "$CRIBL_HOST/api/v1/p/$PACK_ID/system/inputs/$1"
}

# expect_event SOURCE SECONDS TEST [MARKER]: capture one event from SOURCE after its Pipeline and
# check it with TEST, a jq condition. With MARKER, the event's text must contain it.
expect_event() {
  local source=$1 seconds=$2 test=$3 marker=${4:-} id
  id="$(jq -er --arg id "$source" '.items[] | select(.id == $id) | .type' "$INPUTS"):$PACK_ID.$source"
  jq -nc --arg id "$id" --arg marker "$marker" --argjson duration "$seconds" \
    '{duration: $duration, level: 3, maxEvents: 1,
      filter: ("__inputId === " + ($id | @json) +
        (if $marker == "" then "" else " && JSON.stringify(__e).includes(" + ($marker | @json) + ")" end))}' |
    api --max-time "$((seconds + 30))" --header 'Content-Type: application/json' \
      --header 'Accept: application/x-ndjson' --data-binary @- "$CRIBL_HOST/api/v1/system/capture" |
    jq -es --arg id "$id" "any(.[]; .__inputId == \$id and ($test))"
}

# expect_file_event SOURCE FILE SECONDS TEST: create FILE, turn on its File Monitor Source, then
# append six marker lines across about 48 seconds so tail-only discovery sees a later append.
expect_file_event() {
  local source=$1 file=$2 marker
  marker=$(uuidgen)
  sudo -n mkdir -p "$(dirname "$file")" && sudo -n touch "$file"
  enable_source "$source"
  (for _ in 1 2 3 4 5 6; do
    printf '{"edge_gate":"%s"}\n' "$marker" | sudo -n tee -a "$file" >/dev/null
    sleep 8
  done) </dev/null >/dev/null 2>&1 &
  expect_event "$source" "$3" "$4" "$marker"
}
