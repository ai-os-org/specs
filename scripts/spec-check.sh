#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# scripts/spec-check.sh: check every change of a PRD, then run strict `openspec validate`.
#
# usage: ./scripts/spec-check.sh <prd-id>
#        (run by /factory:spec-plan, by workspace's open-spec-pr.sh, and in CI by the validate workflow)
#
# For each change in briefs/<prd>/plan.yaml, in plan order:
#   - its id is kebab-case, at most 43 characters
#   - openspec/changes/<id>/ exists (or the change is already archived, and then nothing else is checked)
#   - its .openspec.yaml agrees with the plan: x-prd, x-order (its position), x-repos, x-depends-on
#   - x-repos are repos in the catalog, and every dependency comes earlier in the plan or exists on main
#   - its delta specs have at least one "#### Scenario:", and each new capability has a real "## Purpose"
#   - it's small enough: at most MAX_TASKS tasks, MAX_GROUPS task groups and MAX_KB of Markdown; otherwise split it
#
# exit: 0 all ok · 1 anything failed (each failure is printed as "FAIL …")
# No `set -e`: the checks keep going, so one run reports every failure.
# -----------------------------------------------------------------------------
set -uo pipefail
prd=${1:?prd id}
cd "$(dirname "$0")/.." || exit 1   # the specs repo root

# Size limits; override with environment variables.
MAX_TASKS=${MAX_TASKS:-25}
MAX_GROUPS=${MAX_GROUPS:-6}
MAX_KB=${MAX_KB:-40}

plan="briefs/$prd/plan.yaml"
[ -f "$plan" ] || { echo "missing $plan"; exit 1; }
known_repos=$(yq '.repos[] | select(.kind != "specs") | .name' repos.yaml)
ok=true   # set to false by any failed check. `$ok` runs at the end as the command `true` or `false`
i=0       # the change's position in the plan, from 1

# fail <message>: report a failed check. The run carries on.
fail() { echo "FAIL $1"; ok=false; }

# archived <id>: the change is already archived, here or on origin/main. Archive folders are named <date>-<id>.
archived() {
  ls -d openspec/changes/archive/*-"$1" >/dev/null 2>&1 \
    || git ls-tree -d --name-only origin/main openspec/changes/archive/ 2>/dev/null | grep -Eq -- "-$1\$"
}

for ch in $(yq '.changes[].id' "$plan"); do
  i=$((i + 1))
  dir="openspec/changes/$ch"
  meta="$dir/.openspec.yaml"
  entry=".changes[$((i - 1))]"   # this change's yq path in plan.yaml

  # The id.
  [[ "$ch" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] && [ ${#ch} -le 43 ] || fail "$ch: kebab-case id, at most 43 characters"

  # The change folder.
  if [ ! -f "$meta" ]; then
    if archived "$ch"; then echo "done $ch (archived)"; else fail "$ch: no change folder"; fi
    continue
  fi

  # The metadata agrees with the plan.
  [ "$(yq '.["x-prd"]' "$meta")" = "$prd" ] || fail "$ch: x-prd is not $prd"
  [ "$(yq '.["x-order"]' "$meta")" = "$i" ] || fail "$ch: x-order must be $i"
  for repo in $(yq '.["x-repos"][]' "$meta"); do
    grep -qx "$repo" <<<"$known_repos" || fail "$ch: unknown repo $repo"
  done
  [ "$(yq '.["x-repos"] | sort | join(",")' "$meta")" = "$(yq "$entry.repos | sort | join(\",\")" "$plan")" ] \
    || fail "$ch: x-repos differs from plan.yaml"
  [ "$(yq '.["x-depends-on"] // [] | sort | join(",")' "$meta")" = "$(yq "$entry.depends_on // [] | sort | join(\",\")" "$plan")" ] \
    || fail "$ch: x-depends-on differs from plan.yaml"

  # Dependencies: an earlier change in this plan, or a change (open or archived) that's already on main.
  for dep in $(yq '.["x-depends-on"] // [] | .[]' "$meta"); do
    dep_index=$(yq ".changes | to_entries | .[] | select(.value.id == \"$dep\") | .key" "$plan")
    if [ -n "$dep_index" ]; then
      [ "$dep_index" -lt $((i - 1)) ] || fail "$ch: depends on $dep, which comes later"
    else
      git ls-tree -d --name-only origin/main openspec/changes/ openspec/changes/archive/ 2>/dev/null | grep -Eq -- "(/|-)$dep\$" \
        || fail "$ch: unknown dependency $dep"
    fi
  done

  # At least one scenario (each needs a tagged e2e test; see workspace's scripts/scenario-check.sh).
  scenarios=$(find "$dir/specs" -name spec.md -exec grep -h '^#### Scenario:' {} + 2>/dev/null | wc -l)
  [ "$scenarios" -gt 0 ] || fail "$ch: no '#### Scenario:' in its delta specs"

  # A new capability (one with no openspec/specs/<cap>/ yet) needs a real Purpose. Otherwise archive leaves a
  # placeholder that strict validate rejects.
  for spec in "$dir"/specs/*/spec.md; do
    [ -f "$spec" ] || continue
    cap=$(basename "$(dirname "$spec")")
    [ -f "openspec/specs/$cap/spec.md" ] && continue
    purpose=$(awk '/^## Purpose/{f=1; next} /^## /{f=0} f' "$spec" | tr -s '[:space:]' ' ' | sed 's/^ //; s/ $//')
    [ ${#purpose} -ge 50 ] || fail "$ch: new capability '$cap' needs a '## Purpose' of at least 50 characters in specs/$cap/spec.md"
  done

  # Size: tasks are "- [ ]" or "- [x]" lines in tasks.md, and groups are its "## " headings.
  tasks=$(grep -cE '^[[:space:]]*- \[[ xX]\]' "$dir/tasks.md" 2>/dev/null || true)
  groups=$(grep -c '^## ' "$dir/tasks.md" 2>/dev/null || true)
  kb=$(( $(find "$dir" -name '*.md' -exec cat {} + | wc -c) / 1024 ))
  if [ "${tasks:-0}" -le "$MAX_TASKS" ] && [ "${groups:-0}" -le "$MAX_GROUPS" ] && [ "$kb" -le "$MAX_KB" ]; then
    echo "ok   $ch  tasks=${tasks:-0} groups=${groups:-0} size=${kb}KB scenarios=$scenarios"
  else
    fail "$ch  tasks=${tasks:-0}/$MAX_TASKS groups=${groups:-0}/$MAX_GROUPS size=$kb/${MAX_KB}KB — split it"
  fi
done

[ "$i" -gt 0 ] || fail "$plan lists no changes"
openspec validate --all --strict --no-interactive >/dev/null || fail "openspec validate --all --strict"
$ok
