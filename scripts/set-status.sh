#!/usr/bin/env bash
# usage: set-status.sh <issue-url> <Status name>   |   set-status.sh --get <issue-url>
# GH_TOKEN = an App token with org Projects read/write. Never run by developers or agents.
set -euo pipefail; OWNER=ai-os-org
N=${PROJECT:-$(yq '.project_number' "$(dirname "$0")/../repos.yaml")}
if [ "${1:-}" = --get ]; then
  gh issue view "$2" --json projectItems -q '.projectItems[0].status.name // ""'; exit 0; fi
url=${1:?issue url}; status=${2:?status name}
fields=$(gh project field-list "$N" --owner "$OWNER" --format json)
fid=$(jq -r '.fields[] | select(.name == "Status").id' <<<"$fields")
oid=$(jq -r --arg s "$status" '.fields[] | select(.name == "Status").options[] | select(.name == $s).id' <<<"$fields")
[ -n "$oid" ] || { echo "unknown status $status"; exit 1; }
pid=$(gh project view "$N" --owner "$OWNER" --format json -q .id)
iid=$(gh project item-add "$N" --owner "$OWNER" --url "$url" --format json -q .id)   # idempotent
gh project item-edit --id "$iid" --project-id "$pid" --field-id "$fid" --single-select-option-id "$oid" >/dev/null
echo "$url → $status"
