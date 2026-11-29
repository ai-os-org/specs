# PRD: Toy ping endpoint   (prd id: toy, brief: briefs/toy/brief.md)
## Summary
Add a trivial, unauthenticated `GET /toy/ping` endpoint to svc-orders, covered by
Playwright API tests in e2e-tests, to smoke-test the factory flow.
## User stories
- As a factory maintainer, I call `GET /toy/ping` and get a fixed reply, so I can
  see that a change shipped through the whole flow.
## Functional requirements (numbered; each SHALL/MUST and testable)
1. svc-orders SHALL expose `GET /toy/ping` without authentication.
2. The endpoint SHALL respond `200` with `Content-Type: application/json` and body `{"pong": true}`.
3. The endpoint SHALL respond `405` to any method other than GET (and HEAD, if the framework adds it).
## Acceptance scenarios (GIVEN/WHEN/THEN; each becomes an OpenSpec scenario and a Playwright test)
### Scenario: Ping returns pong
- GIVEN svc-orders is running
- WHEN a client sends `GET /toy/ping`
- THEN the response status is 200
- AND the JSON body is `{"pong": true}`
### Scenario: Ping rejects other methods
- GIVEN svc-orders is running
- WHEN a client sends `POST /toy/ping`
- THEN the response status is 405
## Non-functional (performance, security, accessibility, observability)
- No secrets or user data in the response. Normal request logging only.
## Interfaces and contracts (APIs, events, schema changes)
- New HTTP endpoint `GET /toy/ping` → `200 {"pong": true}`. No events, no schema changes.
## Affected repos (names from repos.yaml)
- svc-orders, e2e-tests
## Rollout, migration, rollback
- Ships on merge; no flag, no migration. Rollback: /factory:feature-revert.
## Out of scope
- UI, auth, persistence, other services.
