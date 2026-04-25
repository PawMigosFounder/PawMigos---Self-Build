# PawMigos — Phase 1 Sprint Plan

**Version:** 1.0
**Companion to:** 01_PRD.md, 02_Architecture.md
**Total duration:** 14 sprints × 1 week = ~14 weeks to production launch
**Team assumption:** 1 backend developer, 1 Flutter developer, Rahul (PM/founder)

The sprints are sequenced so that each unlocks the next. Parallel tracks (backend + mobile) are noted.

---

## Sprint Overview

| # | Theme | Duration | Outcome |
|---|-------|----------|---------|
| 0 | Foundations and setup | 1 week | Dev environment, CI/CD, skeleton repo |
| 1 | Auth and core user | 1 week | OTP login, JWT, role selection |
| 2 | Parent onboarding and pets | 1 week | Parent can set up account and pets |
| 3 | Pet care profiles | 1 week | Care profile capture and enforcement gate |
| 4 | Provider onboarding — part 1 | 1 week | Provider profile, basic onboarding |
| 5 | Provider onboarding — part 2 | 1 week | KYC (Signzy), acceptance prefs, cancellation policy |
| 6 | Services and availability | 1 week | Service creation, pricing models, availability slots |
| 7 | Discovery and marketplace | 1 week | Ahmedabad-gated discovery, provider detail page |
| 8 | Compatibility engine | 1 week | Rule engine, per-pet evaluation, multi-pet aggregation |
| 9 | Booking intent and slot holding | 1 week | Hold-slot flow, pre-payment compat check |
| 10 | Payments integration | 1 week | Razorpay order, verify, webhook, refund triggers |
| 11 | Booking lifecycle and SLA | 1 week | State machine, SLA cron, accept/reject/complete flows |
| 12 | Reviews, disputes, notifications | 1 week | Review + challenge, dispute flow, SMS dispatcher |
| 13 | Admin console | 1 week | Provider mgmt, booking view, dispute queue, review mod |
| 14 | Hardening and launch | 1 week | Perf testing, i18n polish, security review, production cutover |

**Buffer note:** In practice add 2-3 weeks of slack for the things that always go wrong (KYC vendor integration delays, Razorpay edge cases, mobile app store review). Realistic ship date: 16-17 weeks.

---

## Sprint 0 — Foundations and Setup

**Goal:** Everything compiles, deploys, and the team can start building features on day 1 of Sprint 1.

### Backend

- [ ] Repo setup: monorepo with `/backend`, `/mobile`, `/admin`, `/docs`
- [ ] Node.js + TypeScript + NestJS skeleton
- [ ] PostgreSQL + Redis via Docker Compose for local dev
- [ ] Linting, formatting, pre-commit hooks
- [ ] GitHub Actions: build, test, lint on PR
- [ ] Base Dockerfile and ECS task definitions
- [ ] Sentry integration, structured logger
- [ ] Base response envelope and error handler middleware
- [ ] Health check endpoint `/health`
- [ ] Migration framework set up
- [ ] User, Provider, Pet table initial migrations (schemas from PRD §5)

### Mobile

- [ ] Flutter project initialization
- [ ] State management choice (Riverpod recommended)
- [ ] Navigation structure (GoRouter)
- [ ] API client with auth interceptor
- [ ] Theme and typography system aligned to PawMigos brand
- [ ] i18n scaffolding (English only for Sprint 0; Hindi/Gujarati added in Sprint 14)
- [ ] Mock screens for login, home, profile

### Infra / DevOps

- [ ] AWS account setup (VPC, RDS, ElastiCache, ECS, ECR)
- [ ] Staging environment provisioned
- [ ] Secrets Manager with placeholder secrets
- [ ] Domain and Cloudflare/Route 53 set up
- [ ] Razorpay test account
- [ ] Signzy sandbox access
- [ ] MSG91 test account with DLT template registration started (DLT takes 2-4 weeks, start now)

### Definition of Done

- Developer can clone repo, run `docker-compose up`, hit `/health`
- Staging deployment works via CI/CD
- Flutter app launches and calls staging health endpoint

---

## Sprint 1 — Auth and Core User

**Goal:** OTP login works end-to-end on mobile; user record created with role selection.

### Backend

- [ ] `POST /v1/auth/send-otp` (with MSG91 integration for test SMS)
- [ ] `POST /v1/auth/verify-otp` (creates User if new, returns JWT + refresh token)
- [ ] `GET /v1/auth/me`
- [ ] `POST /v1/auth/refresh`
- [ ] `POST /v1/users/select-role`
- [ ] JWT middleware with role claims
- [ ] Rate limiting on OTP send (5/hr per phone)
- [ ] OTP session storage in Redis (5-min TTL)
- [ ] User seed data: at least one admin user

### Mobile

- [ ] Splash → phone input screen
- [ ] OTP entry screen with resend and countdown
- [ ] Role selection screen (Pet Parent / Service Provider)
- [ ] Token storage (secure storage, not shared prefs)
- [ ] Auth state management and auto-refresh
- [ ] Post-login routing based on role and onboarding status

### Definition of Done

- New user can log in with real phone, see role selection, select role, land on correct onboarding screen
- Token persists across app restarts
- Token auto-refreshes before expiry

---

## Sprint 2 — Parent Onboarding and Pet Creation

**Goal:** A pet parent can complete onboarding and add their first pet.

### Backend

- [ ] `POST /v1/users/parent-onboarding`
- [ ] `PATCH /v1/users/me`
- [ ] `POST /v1/pets`
- [ ] `GET /v1/pets`
- [ ] `GET /v1/pets/{id}`
- [ ] `PATCH /v1/pets/{id}`
- [ ] `POST /v1/pets/{id}/archive`
- [ ] Validation rules for pet creation (all required fields enforced)
- [ ] Image upload endpoint for pet photo (S3 public bucket)

### Mobile

- [ ] Parent onboarding flow: name → city (Ahmedabad-gated dropdown) → photo (optional) → has pet? Y/N
- [ ] "No pet yet" flow → home screen with "browsing only" state
- [ ] Add pet form: name, type, breed, age group, sex, weight, neuter status, photo
- [ ] Pet list screen
- [ ] Pet detail and edit screen
- [ ] Pet archive (with confirmation)

### Definition of Done

- Parent can complete onboarding, add multiple pets, edit and archive them
- Pet photo upload works
- City dropdown behavior: Ahmedabad = full access, others = "Coming soon"

---

## Sprint 3 — Pet Care Profiles

**Goal:** Structured care profile capture and enforcement gate before booking.

### Backend

- [ ] `PUT /v1/pets/{id}/care-profile`
- [ ] `GET /v1/pets/{id}/care-profile`
- [ ] Care profile completeness check (required fields mapped in PRD §5.5)
- [ ] On completion, set `pet.care_profile_completed = true`

### Mobile

- [ ] Multi-step care profile form: Health → Behavior → Feeding → Emergency
- [ ] Progress indicator
- [ ] "Skip for now" option (profile incomplete, booking will later force completion)
- [ ] Care profile view/edit on pet detail screen

### Definition of Done

- Care profile can be filled, saved, edited
- `care_profile_completed` flag correctly reflects state
- UI clearly indicates profile completeness on pet detail

---

## Sprint 4 — Provider Onboarding (Part 1)

**Goal:** A provider can reach the point of "awaiting KYC" with all non-KYC profile data captured.

### Backend

- [ ] `POST /v1/providers/onboarding` (creates Provider row, status = draft)
- [ ] `GET /v1/providers/me`
- [ ] `PATCH /v1/providers/me`
- [ ] Provider role assignment on first provider onboarding

### Mobile

- [ ] Provider onboarding flow intro
- [ ] Display name, business name (optional), bio, city
- [ ] Profile photo upload
- [ ] Provider dashboard skeleton (no services/slots yet — placeholders)
- [ ] Role switcher in profile menu

### Definition of Done

- User with parent role can add provider role and complete basic provider onboarding
- Provider status visible as `draft` (not yet active)
- Role switching works end-to-end

---

## Sprint 5 — Provider Onboarding (Part 2): KYC, Preferences, Policy

**Goal:** Provider completes KYC via Signzy, sets acceptance preferences, and defines cancellation policy. Provider is now eligible for activation.

### Backend

- [ ] Signzy sandbox integration (init, callback handling)
- [ ] `POST /v1/providers/kyc/init`
- [ ] `POST /v1/providers/kyc/complete`
- [ ] KYC retry logic (max 3, 30-min cooldown)
- [ ] `PUT /v1/providers/acceptance-preferences`
- [ ] `GET /v1/providers/acceptance-preferences`
- [ ] `PUT /v1/providers/cancellation-policy`
- [ ] `GET /v1/providers/cancellation-policy`
- [ ] Provider activation check: triggers whenever any required field completes

### Mobile

- [ ] KYC start screen with privacy disclosure
- [ ] KYC webview / SDK integration (Signzy flow)
- [ ] KYC failure + retry screen
- [ ] Acceptance preferences form: pet types, max size, vaccination req, breed restrictions, senior pets, etc.
- [ ] Cancellation policy form: free hours, late note, no-show note, preview of final display text

### Definition of Done

- Real provider can pass sandbox KYC
- Acceptance preferences persisted and retrievable
- Cancellation policy persisted and displayed in preview
- Provider status advances through draft → pending_kyc → active as conditions met

---

## Sprint 6 — Services and Availability

**Goal:** Provider creates bookable services and availability slots; activation completes.

### Backend

- [ ] `POST /v1/providers/services`
- [ ] `GET /v1/providers/services`
- [ ] `PATCH /v1/providers/services/{id}`
- [ ] `DELETE /v1/providers/services/{id}`
- [ ] Pricing validation per pricing type
- [ ] `POST /v1/providers/availability-slots`
- [ ] `GET /v1/providers/availability-slots`
- [ ] `PATCH /v1/providers/availability-slots/{id}`
- [ ] `DELETE /v1/providers/availability-slots/{id}`
- [ ] No-overlap validation on slots per provider-service
- [ ] Final activation: provider.is_visible = true when all criteria met

### Mobile

- [ ] Service list screen
- [ ] Create/edit service form with pricing type selector
- [ ] Pricing preview calculation (live as user types)
- [ ] Availability slot list
- [ ] Slot creation UI: day of week, start/end time, capacity
- [ ] Provider "go live" confirmation when activation criteria met

### Definition of Done

- Provider can create multiple services with different pricing types
- Provider can create weekly availability slots
- On completing all activation criteria, provider becomes visible in discovery (testable in Sprint 7)

---

## Sprint 7 — Discovery and Marketplace

**Goal:** Pet parents in Ahmedabad can browse verified active providers.

### Backend

- [ ] `GET /v1/providers?city=...&category=...&sort=default`
- [ ] Ranking logic: verified > rating > response rate > recent activity
- [ ] Pagination
- [ ] `GET /v1/providers/{id}` — public profile view
- [ ] `GET /v1/providers/{id}/availability?date=...`
- [ ] Non-Ahmedabad city handling (return "Coming soon" response)
- [ ] Redis caching on discovery list (60s TTL)

### Mobile

- [ ] Marketplace home screen with category tiles
- [ ] Provider list screen with filters (category, sort)
- [ ] Provider card: photo, name, rating, category, starting price
- [ ] Provider detail screen: bio, services list, reviews section (placeholder), cancellation policy, availability calendar
- [ ] "Coming soon" state for non-Ahmedabad users

### Definition of Done

- Active Ahmedabad providers appear in discovery
- Ranking correctly orders results
- Pagination works
- Provider detail loads all sections
- Non-Ahmedabad users see correct empty state

---

## Sprint 8 — Compatibility Engine

**Goal:** Deterministic compatibility evaluation per pet, ready to plug into booking flow.

### Backend

- [ ] Compatibility module per Architecture §10
- [ ] Each rule implemented as isolated class with unit tests
- [ ] `POST /v1/bookings/check-compatibility` endpoint
- [ ] Multi-pet aggregation logic
- [ ] Compatibility snapshot shape locked (Architecture §10.2)
- [ ] Unit test coverage ≥ 90% on compatibility module

### Mobile

- [ ] Pet selection screen in booking flow (1-3 pets)
- [ ] Compatibility result display per pet
- [ ] "Blocked" state: cannot proceed, clear reason shown
- [ ] "Review required" state: acknowledgment checkbox before proceeding
- [ ] "Compatible" state: clean pass

### Definition of Done

- Every rule in PRD §8.3 has a unit test
- Mobile booking flow correctly blocks/warns/proceeds based on result
- Multi-pet aggregation correctly calculated

---

## Sprint 9 — Booking Intent and Slot Holding

**Goal:** User can select a slot and hold it for 10 minutes pending payment.

### Backend

- [ ] SlotHold table + indexes
- [ ] `POST /v1/bookings/hold-slot`
- [ ] Conflict detection: holds + active bookings vs slot_capacity
- [ ] Idempotency key handling (24h validity)
- [ ] SlotHold cleanup worker (every 60s)
- [ ] Integration test: two concurrent hold attempts on capacity=1 slot

### Mobile

- [ ] Booking flow: provider → service → pets → date → slot
- [ ] Slot availability fetch with visual markers
- [ ] Pre-hold compatibility re-check
- [ ] "Slot held, complete payment within 10:00" countdown screen
- [ ] Slot expiry UX: "Your hold expired, please try again"

### Definition of Done

- Concurrent users cannot double-hold a capacity=1 slot
- Hold auto-expires after 10 min
- Idempotent retries return existing hold

---

## Sprint 10 — Payments Integration

**Goal:** Full Razorpay flow: create order, checkout, verify, webhook, refund triggers.

### Backend

- [ ] Razorpay client module
- [ ] `POST /v1/payments/create-order`
- [ ] `POST /v1/payments/verify` (signature verification + Razorpay API confirmation)
- [ ] `POST /v1/payments/webhook` (signature verification, idempotency via event ID)
- [ ] Webhook handlers: `payment.captured`, `payment.failed`, `refund.processed`, `refund.failed`
- [ ] Refund initiation service
- [ ] Refund reconciliation worker (every 5 min)
- [ ] Payment entity persistence
- [ ] Transaction: verify + booking creation + slot hold consumption

### Mobile

- [ ] Razorpay Flutter SDK integration
- [ ] Checkout launch from booking flow
- [ ] Verify call after checkout success
- [ ] Booking confirmation screen on success
- [ ] Payment failure state with retry

### Definition of Done

- End-to-end test transaction (sandbox) completes: hold → pay → booking pending
- Webhook correctly reconciles if mobile client misses verify call
- Invalid webhook signature rejected and logged
- Refund trigger works (manually tested via provider rejection in Sprint 11)

---

## Sprint 11 — Booking Lifecycle and SLA

**Goal:** Full booking state machine with accept, reject, cancel, complete, expire flows.

### Backend

- [ ] `POST /v1/bookings/{id}/accept`
- [ ] `POST /v1/bookings/{id}/reject`
- [ ] `POST /v1/bookings/{id}/cancel` (parent, provider, admin variants)
- [ ] `POST /v1/bookings/{id}/complete`
- [ ] State machine enforcement (illegal transitions return error)
- [ ] SLA expiry worker (every 60s)
- [ ] Cancellation event logging for abuse detection
- [ ] Abuse thresholds: 3 parent cancellations / 30d, 2 provider cancellations / 30d
- [ ] Provider response rate calculation (rolling 30d)
- [ ] `recent_activity_at` updated on provider actions
- [ ] Refund triggers: rejection, expiry, parent pre-accept cancel → automatic
- [ ] `GET /v1/bookings` (parent view)
- [ ] `GET /v1/bookings/{id}`

### Mobile

- [ ] Parent: bookings list, booking detail, cancel action with policy display
- [ ] Provider: incoming booking requests with SLA countdown
- [ ] Provider: accept/reject with confirmation
- [ ] Provider: mark complete action
- [ ] Booking status badges and timeline
- [ ] Refund status display on booking detail

### Definition of Done

- Full booking lifecycle testable end-to-end
- SLA expiry correctly fires at 30 min post-notification
- All state transitions respect the state machine
- Provider response rate updates correctly
- Abuse flags set when thresholds hit

---

## Sprint 12 — Reviews, Disputes, Notifications

**Goal:** Post-booking UX complete; SMS dispatcher live.

### Backend

- [ ] `POST /v1/reviews` (validate: booking completed, no existing review, parent owns)
- [ ] `GET /v1/reviews?provider_id=...`
- [ ] Rating aggregation on create and on admin removal
- [ ] `POST /v1/reviews/{id}/challenge` with 72h admin SLA
- [ ] Challenge queue for admin
- [ ] `POST /v1/disputes`
- [ ] `GET /v1/disputes`
- [ ] Notification templates loaded (EN for now)
- [ ] Notification dispatcher worker with MSG91
- [ ] Retry logic: immediate retry once, then ops alert

### Mobile

- [ ] Leave review screen post-completion (rating + text)
- [ ] Provider sees reviews on their profile
- [ ] Provider challenge review flow with reason text
- [ ] Raise dispute flow with type selector
- [ ] Dispute status visible to parent

### Definition of Done

- SMS fires for all 13 trigger events in PRD §19.2
- Review created, displayed, aggregated correctly
- Provider challenge creates admin queue item
- Dispute creation and viewing works

---

## Sprint 13 — Admin Console

**Goal:** Internal ops can manage providers, bookings, disputes, and reviews via web interface.

### Backend

- [ ] Admin middleware and role checks
- [ ] `GET /v1/admin/providers` with filters
- [ ] `POST /v1/admin/providers/{id}/suspend` with side effects (cancel future bookings, refund, notify)
- [ ] `POST /v1/admin/providers/{id}/reinstate`
- [ ] `GET /v1/admin/bookings` with filters
- [ ] `GET /v1/admin/disputes`
- [ ] `PATCH /v1/admin/disputes/{id}` (status update, resolution)
- [ ] `POST /v1/admin/reviews/{id}/remove` with reason
- [ ] Admin audit log writes on every destructive action

### Admin Web (Next.js)

- [ ] Admin login (OTP + email verification for MFA)
- [ ] Providers list with filters and actions
- [ ] Bookings list with filters and detail view
- [ ] Disputes queue with state management
- [ ] Review challenges queue with 72h SLA indicator
- [ ] Cancellation abuse flags list
- [ ] KYC failed providers list with manual reinstate option
- [ ] Audit log viewer

### Definition of Done

- Admin can perform all capabilities in PRD §24.1
- Suspension correctly cascades to bookings and refunds
- All actions logged in audit log

---

## Sprint 14 — Hardening and Launch

**Goal:** Production-ready quality. Ship.

### Backend

- [ ] Load testing on booking flow (target: 50 concurrent bookings without degradation)
- [ ] p95 latency verification against NFR targets
- [ ] Security review: rate limits, PII masking, webhook verification
- [ ] Backup + restore drill
- [ ] Incident runbook drafted
- [ ] Sentry alerts tuned

### Mobile

- [ ] Hindi translations loaded and tested
- [ ] Gujarati translations loaded and tested
- [ ] Layout check across all three languages (no clipping)
- [ ] Accessibility audit: font sizes, tap targets, color contrast
- [ ] App Store + Play Store submissions (allow 2 weeks for review)
- [ ] Analytics events verified end-to-end

### Admin

- [ ] Admin users provisioned
- [ ] Admin training session with ops team

### Launch

- [ ] Production secrets rotated
- [ ] DNS cutover
- [ ] Smoke test on production
- [ ] Monitoring dashboards reviewed
- [ ] First 10 pilot providers onboarded manually
- [ ] Public launch

### Definition of Done

- All PRD §29 Definition of Done checkboxes complete
- Production live and processing real bookings

---

## Risk Register

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| Signzy sandbox access delayed | Medium | High | Start in Sprint 0; have Signzy account created week 1 |
| Razorpay live account KYC delayed | Medium | High | Apply for live account in Sprint 0 |
| MSG91 DLT template approval (2-4 weeks) | High | Medium | Submit templates in Sprint 0, before needed in Sprint 12 |
| Flutter developer velocity slower than backend | Medium | Medium | Mobile-first design reviews in each sprint; avoid backend getting 3 sprints ahead |
| App store review rejection | Medium | High | Submit in Sprint 13 staging build; have privacy policy and content ratings ready |
| Integration edge cases in payment reconciliation | High | High | Extensive sandbox testing in Sprint 10; consider Sprint 11 overflow for edge cases |
| Underestimated i18n effort | Medium | Medium | Externalize strings from Sprint 1; do not defer to Sprint 14 |

---

## Parallel Tracks

To compress the timeline, the following can run in parallel:

- **Mobile track:** Sprints 1-14 continuous; always 1 sprint behind backend for feature integration
- **Backend track:** Sprints 1-14 as listed
- **Admin console:** Can start at Sprint 6; main work in Sprint 13
- **DevOps/infra:** Sprint 0 primary, ongoing throughout
- **Design/UX:** Should be 1-2 sprints ahead of mobile work; dedicated design time in Sprint 0 for system, then feature-by-feature

If Rahul has only one developer and relies on AI heavily for execution, timeline stretches: figure 18-22 weeks realistically. If two developers (one backend, one mobile), 14-16 weeks is achievable.

---

*End of Sprint Plan*
