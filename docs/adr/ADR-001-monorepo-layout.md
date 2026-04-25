# ADR-001: Monorepo Layout

**Status:** Accepted
**Date:** 2026-04-23
**Decision-maker:** Rahul (with cto-architect)

## Context

PawMigos ships three tightly-coupled codebases at launch:

1. The Flutter mobile app (parent + provider modes in a single binary).
2. The NestJS backend API.
3. The admin web console (built later in Sprint 5, separately auth'd).

They share contract-level concerns — DTO shapes, enum values, error codes, booking-state semantics — and most Sprint-0 through Sprint-5 work will touch at least two of them in the same PR. The shared spec documents (`01_PRD.md`, `02_Architecture.md`, `03_Sprint_Plan.md`, `04_User_Stories.md`) are authoritative for both client and server.

Rahul is a solo founder working with Claude Code. Context-switching across git remotes, separate CI setups, and divergent review histories is friction he cannot afford.

## Decision

Use a **single-repo monorepo** with the following top-level layout:

```
pawmigos_flutter_clean/            (git root)
├── CLAUDE.md                      # org operating manual
├── README.md                      # top-level run instructions
├── 01_PRD.md                      # source-of-truth docs
├── 02_Architecture.md
├── 03_Sprint_Plan.md
├── 04_User_Stories.md
├── .claude/agents/                # 22 Claude Code subagents
├── .github/workflows/             # mobile-ci, backend-ci
├── docs/adr/                      # architecture decision records
├── mobile/                        # Flutter app
├── backend/                       # NestJS API
└── admin/                         # admin web console (Sprint 5+)
```

Each of `mobile/`, `backend/`, `admin/` is self-contained: it owns its own `package.json` / `pubspec.yaml`, its own dependencies, its own test runner, and its own CI pipeline. The root does not install a workspace manager (no pnpm-workspace, no turborepo) in Sprint 0 — it would be overkill for the current scale.

CI is scoped by path filter (`mobile-ci` runs when `mobile/**` changes, `backend-ci` when `backend/**` changes). The review gates defined in `CLAUDE.md` still apply across the whole repo.

## Alternatives considered

**Polyrepo (three separate GitHub repos).** Rejected. Cross-cutting changes — e.g. "rename `booking.status` to `booking.state`" — would need coordinated PRs across three repos. Too expensive for a solo builder. Also makes it harder for Claude Code agents to reason about contract drift.

**npm/pnpm workspaces at the root.** Rejected for Sprint 0. The mobile app is Dart, not Node — it wouldn't benefit. And two Node packages (backend + admin) don't yet need shared dependency hoisting. Revisit when `admin/` lands.

**Nx or Turborepo.** Rejected. The toolchain overhead is not justified for three packages with different language runtimes. The review gates and CLAUDE.md workflow already give us the coordination we'd buy from a meta-tool.

## Consequences

**Positive**
- One `git status` shows everything. One PR review history. One place for ADRs.
- Claude Code sessions can open the whole tree; agents can cross-reference `01_PRD.md` from either mobile or backend work without clone-gymnastics.
- Contract changes are enforced in a single PR — the `api-contract-reviewer` agent gets both sides of the contract in one diff.

**Negative**
- A commit that touches only `mobile/` still pulls the full repo for CI checkout. Negligible at this size.
- If we ever open-source just the mobile app (unlikely), extracting it later requires a `git filter-repo` pass.
- Admin and backend teams would eventually share a `packages/common` — deferred to Sprint 5 when admin actually lands.

## Follow-ups

- ADR-002 will cover backend module layout once auth + user modules exist.
- When `admin/` is scaffolded (Sprint 5), re-evaluate adopting pnpm workspaces for the two Node packages.
