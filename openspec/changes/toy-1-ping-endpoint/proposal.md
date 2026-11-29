# Proposal

## Why

The factory flow (spec → card → feature branches → verify → QA → merge → closeout) has not yet run on this
workspace. A trivial, risk-free endpoint lets us exercise every step end to end (see briefs/toy/brief.md).

## What Changes

- svc-orders gains an unauthenticated `GET /toy/ping` endpoint that returns `200 {"pong": true}` as JSON.
- Any other method on `/toy/ping` gets `405` with an `Allow: GET` header.
- e2e-tests gains `tests/toy-1-ping-endpoint.spec.ts`, one Playwright API test per scenario.
- No existing behaviour changes; nothing breaking.

## Capabilities

### New Capabilities
- `toy-ping`: a fixed liveness reply from svc-orders that does not touch the database, used to smoke-test delivery.

### Modified Capabilities
- None.

## Impact

- svc-orders: `src/server.js` routing and `docs/api.md`. No new dependencies, env vars, seed data or schema changes.
- e2e-tests: one new spec file. It calls svc-orders on the Compose network; no `compose.yaml` change.
