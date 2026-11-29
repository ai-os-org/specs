<!-- Spec PR (spec/<prd>) or archive PR (spec/archive-<id>). Opened by /factory:spec-pr or /factory:feature-closeout. -->
## What
- PRD: `briefs/<prd>/prd.md` · order of record: `briefs/<prd>/plan.yaml`

## Checklist
- [ ] `./scripts/spec-check.sh <prd>` passes (CI repeats it in `validate`)
- [ ] Every change sets `x-prd`, `x-order`, `x-depends-on`, `x-repos`
- [ ] Every `#### Scenario:` is testable and will get a Playwright test tagged `@<change-id>/<slug>`
- [ ] No edits to `repos.yaml`, `GUARDRAILS.md`, `.github/` or `openspec/changes/archive/` (spec PRs only)
