# toy-ping Specification

## Purpose

Gives svc-orders a fixed, unauthenticated ping reply that does not touch the database, so the delivery
pipeline can be smoke-tested end to end with a change that carries no risk.

## Requirements

### Requirement: Ping replies with pong
svc-orders SHALL answer `GET /toy/ping` without authentication with status 200, a `Content-Type` of
`application/json`, and the JSON body `{"pong": true}`. The reply SHALL NOT depend on the database.

#### Scenario: Ping returns pong
- **GIVEN** svc-orders is running
- **WHEN** a client sends `GET /toy/ping`
- **THEN** the response status is 200
- **AND** the `Content-Type` is `application/json`
- **AND** the JSON body is `{"pong": true}`

### Requirement: Ping rejects other methods
svc-orders SHALL answer any method other than GET on `/toy/ping` with status 405 and an `Allow: GET` header.

#### Scenario: Ping rejects other methods
- **GIVEN** svc-orders is running
- **WHEN** a client sends `POST /toy/ping`
- **THEN** the response status is 405
- **AND** the `Allow` header is `GET`
