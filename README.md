# PawMigos

A two-sided marketplace connecting pet parents with vetted pet-service providers in India. Launching in Ahmedabad.

**Status:** Sprint 0 (repo scaffolding + plumbing smoke test). Business features begin in Sprint 1.

## Repo layout

```
pawmigos_flutter_clean/
├── CLAUDE.md                 # engineering-org operating manual (Claude Code)
├── 01_PRD.md                 # product requirements (source of truth)
├── 02_Architecture.md        # technical architecture
├── 03_Sprint_Plan.md         # execution sequence
├── 04_User_Stories.md        # 77 user stories w/ acceptance criteria
├── .claude/agents/           # 22 specialized subagents (4 tiers)
├── .github/workflows/        # mobile-ci, backend-ci
├── docs/adr/                 # architecture decision records
├── mobile/                   # Flutter app (parent + provider)
├── backend/                  # NestJS API
└── admin/                    # admin console (Sprint 5+)
```

See [`docs/adr/ADR-001-monorepo-layout.md`](docs/adr/ADR-001-monorepo-layout.md) for why this lives in one repo.

## Sprint 0 milestone

A single verifiable thing: the Flutter app starts up, calls `GET /health` on the backend, and renders the backend's status on the Welcome screen.

Run it end to end:

```bash
# 1. Start backend dependencies + API
cd backend
cp .env.example .env
npm install
docker compose up -d
npm run start:dev                    # http://localhost:3000

# 2. In a second terminal, run the mobile app
cd mobile
flutter pub get

# Android emulator (10.0.2.2 maps to host's localhost):
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000 --dart-define=APP_ENV=dev

# iOS simulator (can hit localhost directly):
flutter run --dart-define=API_BASE_URL=http://localhost:3000 --dart-define=APP_ENV=dev

# Physical device (use your Mac's LAN IP):
flutter run --dart-define=API_BASE_URL=http://192.168.x.x:3000 --dart-define=APP_ENV=dev
```

What you should see on Welcome:

- Loading: "Checking backend…" pill
- Success: green "Backend ok · v0.1.0" pill
- Failure: red "Backend unreachable" pill with a Retry button

If the red pill appears, double-check the `API_BASE_URL` you passed matches where the backend is reachable from the simulator/device.

## Everyday commands

**Mobile**

```bash
cd mobile
flutter analyze                  # static analysis (CI runs this)
flutter test                     # smoke test (CI runs this)
dart format .                    # formatter
```

**Backend**

```bash
cd backend
npm run start:dev                # watch mode
npm test                         # unit tests
npm run lint                     # eslint
npm run build                    # type-check + emit to dist/
```

## Tech stack

- **Mobile:** Flutter (Dart 3.11.5), Riverpod, GoRouter, Dio, flutter_secure_storage, Material 3.
- **Backend:** NestJS 10, TypeScript 5, Postgres 15, Redis 7. TypeORM/Prisma added in Sprint 1.
- **Infra (dev):** Docker Compose for Postgres and Redis; backend runs on the host for hot-reload.
- **CI:** GitHub Actions; path-scoped workflows per app.
- **Third-party:** Razorpay (payments), Signzy (KYC), MSG91 (SMS OTP). Wired sprint-by-sprint.

See [`02_Architecture.md`](02_Architecture.md) for the full architecture.

## How work is done here

This repo uses a deliberate engineering-org structure enforced by Claude Code subagents. Read [`CLAUDE.md`](CLAUDE.md) before making non-trivial changes. Key rules:

- Every feature flows through the chain: product-translator → sprint-planner → implementer → review gates → release-readiness-reviewer.
- The 22 locked PRD decisions in `CLAUDE.md` are non-negotiable without explicit user override.
- Money is paise (integer); timestamps are UTC at rest and IST for display; PII is encrypted; no secrets in code.

## License

Private. All rights reserved.
