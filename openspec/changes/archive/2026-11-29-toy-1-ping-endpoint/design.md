# Design

## Context

svc-orders is a plain `node:http` server (`src/server.js`) with an if-chain router; unmatched routes return
`404 {"error":"not found"}`. The e2e Compose service only sets `BASE_URL=http://web-app:3000`, but it shares the
Compose network with `svc-orders:8080`.

## Goals / Non-Goals

**Goals:** smallest possible code change; tests that hit svc-orders directly.

**Non-Goals:** a web-app route for ping; a general method-not-allowed mechanism for other routes.

## Decisions

- **Route in the existing if-chain, before the 404 fallback.** Match `url.pathname === '/toy/ping'`: GET returns
  `json(res, 200, { pong: true })`; any other method sets `Allow: GET` and returns `json(res, 405, { error: 'method not allowed' })`.
  Alternative (a router library) adds a dependency for one route.
- **No database call.** Unlike `/health`, ping must answer even if Postgres is slow, so it stays a pure reply.
- **e2e reaches svc-orders directly.** Tests use Playwright's `request` fixture against
  `process.env.ORDERS_URL ?? 'http://svc-orders:8080'`. Alternative (adding `ORDERS_URL` to the e2e service in
  `compose.yaml`) needs a separate reviewed workspace PR; the fallback keeps this change to two repos.
  The e2e service waits on web-app, which itself waits for svc-orders to be healthy, so svc-orders is up first.

## Risks / Trade-offs

- [Hard-coded host in tests] → overridable with `ORDERS_URL`; the host matches `env/web-app.env`.
- [Endpoint left in production after the smoke test] → harmless fixed reply; removal decided in the brief's open question.
