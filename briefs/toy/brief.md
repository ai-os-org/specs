# Brief: Toy ping endpoint (factory smoke test)
## Problem and evidence
This is a test PRD. It exists to exercise the factory flow end to end
(spec-prd → spec-plan → spec-pr → feature-* → closeout) with the smallest
possible real change. No user problem; the evidence is that the flow has not
yet been run on this workspace.
## Users and jobs to be done
- Factory maintainers: confirm every factory step works on a trivial change.
## Desired outcome and success metrics
- One change goes from PRD to merged and closed out with no manual board or git work.
- Its Playwright scenarios pass in /factory:feature-verify and in QA.
## Constraints (legal, security, deadlines)
- No data, no auth, no schema changes. No deadline.
## Out of scope
- Any user-facing UI, persistence, or production rollout beyond the normal merge.
## Open questions
- TODO: keep the endpoint after the smoke test, or remove it with /factory:feature-revert?
