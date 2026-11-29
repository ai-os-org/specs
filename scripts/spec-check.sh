#!/usr/bin/env bash
# usage: specs/scripts/spec-check.sh <prd-id> — ids, repos, order, sizes and scenarios for every change of a PRD, then openspec validate
set -uo pipefail; prd=${1:?prd id}; cd "$(dirname "$0")/.." || exit 1
MAX_TASKS=${MAX_TASKS:-25}; MAX_GROUPS=${MAX_GROUPS:-6}; MAX_KB=${MAX_KB:-40}
plan="briefs/$prd/plan.yaml"; [ -f "$plan" ] || { echo "missing $plan"; exit 1; }
known=$(yq '.repos[] | select(.kind != "specs") | .name' repos.yaml); ok=true; i=0
archived() { ls -d openspec/changes/archive/*-"$1" >/dev/null 2>&1 \
  || git ls-tree -d --name-only origin/main openspec/changes/archive/ 2>/dev/null | grep -Eq -- "-$1\$"; }
for ch in $(yq '.changes[].id' "$plan"); do
  i=$((i+1)); d="openspec/changes/$ch"; m="$d/.openspec.yaml"
  [[ "$ch" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] && [ ${#ch} -le 43 ] || { echo "FAIL $ch: kebab-case id, at most 43 characters"; ok=false; }
  if [ ! -f "$m" ]; then
    if archived "$ch"; then echo "done $ch (archived)"; else echo "FAIL $ch: no change folder"; ok=false; fi; continue; fi
  [ "$(yq '.["x-prd"]' "$m")" = "$prd" ] || { echo "FAIL $ch: x-prd is not $prd"; ok=false; }
  [ "$(yq '.["x-order"]' "$m")" = "$i" ] || { echo "FAIL $ch: x-order must be $i"; ok=false; }
  for r in $(yq '.["x-repos"][]' "$m"); do grep -qx "$r" <<<"$known" || { echo "FAIL $ch: unknown repo $r"; ok=false; }; done
  [ "$(yq '.["x-repos"] | sort | join(",")' "$m")" = "$(yq ".changes[$((i-1))].repos | sort | join(\",\")" "$plan")" ] \
    || { echo "FAIL $ch: x-repos differs from plan.yaml"; ok=false; }
  [ "$(yq '.["x-depends-on"] // [] | sort | join(",")' "$m")" = "$(yq ".changes[$((i-1))].depends_on // [] | sort | join(\",\")" "$plan")" ] \
    || { echo "FAIL $ch: x-depends-on differs from plan.yaml"; ok=false; }
  for dep in $(yq '.["x-depends-on"] // [] | .[]' "$m"); do
    di=$(yq ".changes | to_entries | .[] | select(.value.id == \"$dep\") | .key" "$plan")
    if [ -n "$di" ]; then [ "$di" -lt $((i-1)) ] || { echo "FAIL $ch: depends on $dep, which comes later"; ok=false; }
    else git ls-tree -d --name-only origin/main openspec/changes/ openspec/changes/archive/ 2>/dev/null | grep -Eq -- "(/|-)$dep\$" \
           || { echo "FAIL $ch: unknown dependency $dep"; ok=false; }; fi
  done
  sc=$(find "$d/specs" -name spec.md -exec grep -h '^#### Scenario:' {} + 2>/dev/null | wc -l)
  [ "$sc" -gt 0 ] || { echo "FAIL $ch: no '#### Scenario:' in its delta specs"; ok=false; }
  for s in "$d"/specs/*/spec.md; do         # a new capability needs a real Purpose, or archive leaves a placeholder strict validate rejects
    [ -f "$s" ] || continue; cap=$(basename "$(dirname "$s")")
    [ -f "openspec/specs/$cap/spec.md" ] && continue
    p=$(awk '/^## Purpose/{f=1; next} /^## /{f=0} f' "$s" | tr -s '[:space:]' ' ' | sed 's/^ //; s/ $//')
    [ ${#p} -ge 50 ] || { echo "FAIL $ch: new capability '$cap' needs a '## Purpose' of at least 50 characters in specs/$cap/spec.md"; ok=false; }
  done
  tasks=$(grep -cE '^[[:space:]]*- \[[ xX]\]' "$d/tasks.md" 2>/dev/null || true); groups=$(grep -c '^## ' "$d/tasks.md" 2>/dev/null || true)
  kb=$(( $(find "$d" -name '*.md' -exec cat {} + | wc -c) / 1024 ))
  if [ "${tasks:-0}" -le "$MAX_TASKS" ] && [ "${groups:-0}" -le "$MAX_GROUPS" ] && [ "$kb" -le "$MAX_KB" ]; then
    echo "ok   $ch  tasks=${tasks:-0} groups=${groups:-0} size=${kb}KB scenarios=$sc"
  else echo "FAIL $ch  tasks=${tasks:-0}/$MAX_TASKS groups=${groups:-0}/$MAX_GROUPS size=$kb/${MAX_KB}KB — split it"; ok=false; fi
done
[ "$i" -gt 0 ] || { echo "FAIL $plan lists no changes"; ok=false; }
openspec validate --all --strict --no-interactive >/dev/null || { echo "FAIL openspec validate --all --strict"; ok=false; }
$ok
