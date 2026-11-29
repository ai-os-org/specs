#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# scripts/set-status.sh: read or set a card's Status on the org Project.
#
# usage: set-status.sh <issue-url> <Status name>   set it (adds the issue to the Project first if it isn't there)
#        set-status.sh --get <issue-url>           print the current Status ("" when the issue isn't on the Project)
#
# Only the workflows call it (card-sync.yml and spec-merged.yml here, qa-e2e.yml in workspace), with GH_TOKEN set to
# a factory App token that can read and write org Projects. Developers and agents never run it.
# env: PROJECT  the Project number (default: project_number in repos.yaml)
# -----------------------------------------------------------------------------
set -euo pipefail
OWNER=ai-os-org
project=${PROJECT:-$(yq '.project_number' "$(dirname "$0")/../repos.yaml")}

if [ "${1:-}" = --get ]; then
  gh issue view "$2" --json projectItems -q '.projectItems[0].status.name // ""'
  exit 0
fi

url=${1:?issue url}
status=${2:?status name}

# The API works with ids, so look up the Status field, the option named <Status name>, and the Project.
fields=$(gh project field-list "$project" --owner "$OWNER" --format json)
field_id=$(jq -r '.fields[] | select(.name == "Status").id' <<<"$fields")
option_id=$(jq -r --arg s "$status" '.fields[] | select(.name == "Status").options[] | select(.name == $s).id' <<<"$fields")
[ -n "$option_id" ] || { echo "unknown status $status"; exit 1; }
project_id=$(gh project view "$project" --owner "$OWNER" --format json -q .id)

# item-add is idempotent: for an issue already on the Project it returns the existing item.
item_id=$(gh project item-add "$project" --owner "$OWNER" --url "$url" --format json -q .id)
gh project item-edit --id "$item_id" --project-id "$project_id" --field-id "$field_id" --single-select-option-id "$option_id" >/dev/null
echo "$url → $status"
