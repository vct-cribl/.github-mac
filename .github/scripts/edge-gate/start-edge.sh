#!/usr/bin/env bash
# Install Cribl Edge from $EDGE_PKG, sign in with a runner-only password, import the pack built at
# $OUT_LATEST, and check that the installed Sources match default/inputs.yml.
# shellcheck source-path=SCRIPTDIR source=lib.sh
. "$(dirname "$0")/lib.sh"
umask 077

curl -fsSL --retry 3 -o "$RUNNER_TEMP/cribl-edge.pkg" "${EDGE_PKG:?this Cribl version has no macOS Edge package}"
sudo installer -pkg "$RUNNER_TEMP/cribl-edge.pkg" -target /
curl -fsS --retry 20 --retry-all-errors --retry-delay 2 --max-time 3 --output /dev/null "$CRIBL_HOST/api/v1/health"

# Cribl's documented manual reset: put a plaintext password field in users.json.
openssl rand -hex 24 | tr -d '\n' >"$RUNNER_TEMP/edge-password"
users=/opt/cribl/local/cribl/auth/users.json
sudo jq -c --rawfile password "$RUNNER_TEMP/edge-password" \
  'if .username == "admin" then del(.passwd) | .password = $password else . end' "$users" | tee "$RUNNER_TEMP/edge-users.json" >/dev/null
sudo cp "$RUNNER_TEMP/edge-users.json" "$users"

jq -nc --rawfile password "$RUNNER_TEMP/edge-password" '{username: "admin", password: $password}' |
  curl -fsS --noproxy '*' --retry 20 --retry-all-errors --retry-delay 5 --retry-max-time 115 --max-time 5 \
    --header 'Content-Type: application/json' --data-binary @- "$CRIBL_HOST/api/v1/auth/login" |
  jq -er '.token | strings | select(test("^[A-Za-z0-9._-]+$")) | "Authorization: Bearer \(.)"' >"$AUTH"
api --retry 15 --retry-all-errors --retry-delay 2 --retry-max-time 35 --max-time 5 --output /dev/null \
  "$CRIBL_HOST/api/v1/system/inputs"

api --max-time 30 --request PUT --header 'Content-Type: application/octet-stream' \
  --url-query "filename=$(basename "$OUT_LATEST")" --data-binary "@$OUT_LATEST" "$CRIBL_HOST/api/v1/packs" |
  jq -ec --arg id "$PACK_ID" '.source | strings | select(length > 0) | {source: ., $id}' |
  curl --fail-with-body -sS --noproxy '*' --max-time 30 --header "@$AUTH" --header 'Content-Type: application/json' \
    --data-binary @- "$CRIBL_HOST/api/v1/packs" |
  jq -c '{message, count}'

api --max-time 10 --output "$INPUTS" "$CRIBL_HOST/api/v1/p/$PACK_ID/system/inputs?offset=0&limit=100"
yq -o=json '.inputs' default/inputs.yml |
  jq -e --slurpfile response "$INPUTS" \
    'to_entries | map({id: .key, type: .value.type, disabled: .value.disabled}) | sort_by(.id) as $expected
    | $response[0] as $installed
    | ($expected | length) > 0 and $installed.totalCount == ($expected | length)
    and ($installed.items | map({id, type, disabled}) | sort_by(.id)) == $expected'
