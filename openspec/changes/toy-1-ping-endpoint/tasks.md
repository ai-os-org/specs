# Tasks

## 1. svc-orders

- [ ] 1.1 Add the `/toy/ping` route to `src/server.js` before the 404 fallback: GET → `200 {"pong": true}` (JSON, no database call); any other method → `405` with `Allow: GET`. Verify with `./scripts/test.sh svc-orders`.
- [ ] 1.2 Add unit tests in `test/` for the ping reply and the 405 path (factor the handler into a small module under `src/` if needed to test without Postgres). Verify `./scripts/test.sh svc-orders` passes.
- [ ] 1.3 Document `GET /toy/ping` → `{"pong":true}` (other methods → 405) in `docs/api.md`. Verify the entry matches the spec.

## 2. e2e-tests

- [ ] 2.1 Create `tests/toy-1-ping-endpoint.spec.ts` with a describe block tagged `@toy-1-ping-endpoint`, using `request` against `process.env.ORDERS_URL ?? 'http://svc-orders:8080'`. Verify the file lints/typechecks in /factory:feature-verify.
- [ ] 2.2 Add test `@toy-1-ping-endpoint/ping-returns-pong`: `GET /toy/ping` → status 200, `content-type` contains `application/json`, body equals `{ pong: true }`. Verify it passes in /factory:feature-verify.
- [ ] 2.3 Add test `@toy-1-ping-endpoint/ping-rejects-other-methods`: `POST /toy/ping` → status 405 and `allow` header `GET`. Verify it passes in /factory:feature-verify.
