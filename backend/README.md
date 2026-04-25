# PawMigos Backend

NestJS + TypeScript API for the PawMigos marketplace.

Sprint-0 scope is intentionally thin: bootstrap a Nest app, expose `GET /health`, and stand up Postgres + Redis via Docker Compose so the Flutter client has something real to call. Sprint-1A adds a mock phone+OTP auth module (users, otp attempts, JWT). Real SMS delivery (MSG91), refresh-token rotation, and rate limiting land in Sprint-1B. Remaining business modules (pets, services, bookings, payments) follow the workflow defined in the root `CLAUDE.md`.

## Prerequisites

- Node.js 20.x (LTS)
- npm 10.x
- Docker Desktop (for Postgres and Redis)

## First-time setup

```bash
cd backend
cp .env.example .env
npm install
docker compose up -d       # starts postgres + redis
npm run start:dev          # http://localhost:3000
```

Verify:

```bash
curl http://localhost:3000/health
# { "status": "ok", "version": "0.1.0", "timestamp": "..." }
```

## Everyday commands

| Command | What it does |
| --- | --- |
| `npm run start:dev` | Starts the API with file watch. |
| `npm run test` | Runs unit tests (Jest). |
| `npm run lint` | ESLint + auto-fix across `src/` and `test/`. |
| `npm run build` | Type-check and emit to `dist/`. |
| `docker compose up -d` | Brings up Postgres + Redis in the background. |
| `docker compose down` | Stops local dependencies (keeps volumes). |
| `docker compose down -v` | Stops and wipes local data volumes. |

## Layout

```
backend/
├── src/
│   ├── main.ts              # bootstrap + CORS + global pipes
│   ├── app.module.ts        # root module, pulls in HealthModule
│   └── modules/
│       └── health/          # GET /health
├── test/                    # e2e specs (added when business modules land)
├── docker-compose.yml       # local postgres + redis
├── .env.example             # copy to .env
└── package.json
```

## Response shape

`/health` returns a flat object so load balancers and uptime probes can parse it without ceremony:

```json
{ "status": "ok", "version": "0.1.0", "timestamp": "2026-04-23T10:00:00.000Z" }
```

Business endpoints (added in Sprint 1+) use a standard response envelope. `/health` is deliberately exempt and the Flutter `HealthStatus` parser mirrors that choice.

## Contract with the mobile client

`mobile/lib/data/api/health_api.dart` parses this exact shape. If a field here is renamed or removed, the client must change in the same PR and the `api-contract-reviewer` agent must sign off.

## Auth (Sprint 1A — mock OTP)

Four endpoints, all under `/auth`. Real SMS delivery is stubbed; the OTP is generated and bcrypt-hashed server-side, and in non-production the raw code is returned in the response under `devOtp` and also logged to the server console so a human can smoke-test without a real SMS provider.

| Method | Path | Guarded | Purpose |
| --- | --- | --- | --- |
| POST | `/auth/send-otp` | no | Generate & store an OTP for a phone. |
| POST | `/auth/verify-otp` | no | Verify an OTP; issue a JWT; create-or-return user. |
| GET  | `/auth/me` | yes | Return the current authenticated user. |
| POST | `/auth/logout` | yes | Client-side token drop (server-side revocation lands in Sprint-1B). |

**Send OTP**

```bash
curl -X POST http://localhost:3000/auth/send-otp \
  -H 'Content-Type: application/json' \
  -d '{"phone":"9876543210"}'
# { "sent": true, "expiresInSec": 300, "devOtp": "427193" }
```

**Verify OTP**

```bash
curl -X POST http://localhost:3000/auth/verify-otp \
  -H 'Content-Type: application/json' \
  -d '{"phone":"9876543210","code":"427193","role":"parent"}'
# { "accessToken": "eyJ…", "user": { "id": "…", "phone": "+919876543210", "role": "parent", "createdAt": "…" } }
```

**Me / logout** — pass `Authorization: Bearer <accessToken>`.

### Behavior notes

- Phone numbers are normalized to E.164 `+91<10-digit>` before storage. `9876543210`, `+919876543210`, and `919876543210` all map to the same row.
- OTP TTL is 5 minutes. Five bad guesses on the same OTP burn it — request a new one to retry.
- The `role` on verify is honored only on *first* login. Returning users keep their original role regardless of what the client sends; a parent can't flip to provider by passing a different value. Legit role changes will be a separate admin-audited flow.
- Sprint-1A uses long-lived access tokens (default 30d). Sprint-1B will cut access to 15m and introduce `/auth/refresh` with rotation.
- Sprint-1A has no rate limiting on `/auth/send-otp`. Sprint-1B adds per-phone and per-IP limits. Until then, treat this backend as local-dev only.
- Schema is driven by TypeORM `synchronize: true` in dev. Sprint-1B cuts over to migrations governed by the `database-schema-architect` agent.
