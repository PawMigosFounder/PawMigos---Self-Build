# PawMigos — Phase 1 System Architecture

**Version:** 1.0
**Companion to:** 01_PRD.md
**Audience:** Engineering lead, developers, DevOps

---

## Table of Contents

1. Architectural Overview
2. Technology Stack
3. Service Topology
4. API Layer
5. Data Layer
6. Background Workers and Jobs
7. External Integrations
8. Payment Flow Sequence
9. Booking Flow Sequence
10. Compatibility Engine Implementation
11. Slot Locking Implementation
12. Notification System
13. Caching Strategy
14. Security Architecture
15. Deployment Architecture
16. Observability
17. Environment Configuration
18. Data Migration Strategy
19. Scaling Considerations

---

## 1. Architectural Overview

### 1.1 Architecture Style

**Monolithic backend** with modular domain boundaries. No microservices in Phase 1.

Rationale: single-city launch, small team, avoid premature distribution complexity. Module boundaries inside the monolith prepare the codebase for later extraction if needed.

### 1.2 High-Level Topology

```
┌────────────────────────┐    ┌──────────────────────┐
│  Mobile App (Flutter)  │    │  Admin Web Console   │
└───────────┬────────────┘    └──────────┬───────────┘
            │ HTTPS/REST                 │ HTTPS/REST
            │                            │
            └──────────────┬─────────────┘
                           │
                  ┌────────▼─────────┐
                  │  API Gateway     │
                  │  (Nginx / ALB)   │
                  └────────┬─────────┘
                           │
                  ┌────────▼─────────┐
                  │  Monolith API    │
                  │  (Node.js +      │
                  │   TypeScript)    │
                  └────────┬─────────┘
                           │
        ┌──────────────────┼──────────────────┐
        │                  │                  │
  ┌─────▼──────┐    ┌─────▼──────┐    ┌─────▼──────┐
  │ PostgreSQL │    │   Redis    │    │     S3     │
  │  (primary) │    │ (cache +   │    │  (media)   │
  │            │    │  locks)    │    │            │
  └────────────┘    └────────────┘    └────────────┘
        │
  ┌─────▼──────────────────────────────────────────┐
  │         Background Workers (same codebase)     │
  │  • SLA Expiry Worker                           │
  │  • SlotHold Cleanup Worker                     │
  │  • Notification Dispatcher                     │
  │  • Refund Reconciliation Worker                │
  │  • Analytics Event Processor                   │
  │  • Account Purge Worker                        │
  └────────────────────────────────────────────────┘

External services:
  • Razorpay (payments + webhooks)
  • Signzy (KYC + Aadhaar verification)
  • MSG91 or Twilio (SMS)
  • Sentry (error tracking)
```

### 1.3 Internal Module Boundaries

```
src/
  modules/
    auth/
    users/
    pets/
    providers/
    services/
    availability/
    discovery/
    compatibility/
    bookings/
    payments/
    reviews/
    disputes/
    notifications/
    admin/
    analytics/
  shared/
    db/
    redis/
    s3/
    razorpay/
    signzy/
    sms/
    errors/
    middleware/
  workers/
    sla-expiry.worker.ts
    slot-hold-cleanup.worker.ts
    notification-dispatcher.worker.ts
    refund-reconciliation.worker.ts
    account-purge.worker.ts
```

Each module exports a clean public API (service layer) used by controllers and other modules.

---

## 2. Technology Stack

| Layer | Technology | Rationale |
|-------|------------|-----------|
| Mobile | Flutter | Cross-platform, single codebase for iOS + Android |
| API | Node.js + TypeScript (NestJS or Fastify) | Strong typing, ecosystem, hiring pool in India |
| Database | PostgreSQL 15 | ACID, JSON support, widely supported |
| Cache / Locks | Redis 7 | Fast, supports distributed locks, TTL-based holds |
| Object Storage | AWS S3 (Mumbai region) | Indian users, low latency |
| Admin Console | Next.js (React) | Fast iteration, shared TypeScript types with backend |
| Payment | Razorpay | Indian market default, good UPI support |
| KYC | Signzy | Aadhaar eKYC with face match |
| SMS | MSG91 | Indian SMS provider, DLT-compliant |
| Error tracking | Sentry | Standard |
| Deployment | AWS ECS (Fargate) or EC2 Docker | Managed container hosting |
| CDN | Cloudflare | Static assets, DDoS protection |
| CI/CD | GitHub Actions | Standard |

**Choice note:** If the dev team is more comfortable with Python, FastAPI + SQLAlchemy is an equally valid substitute. This document assumes Node.js + TypeScript; adapt as needed.

---

## 3. Service Topology

### 3.1 Production

- 2x API containers (auto-scaling min 2, max 6) behind load balancer
- 1x worker container (can scale to 2 if queue backs up)
- 1x PostgreSQL primary + 1x read replica (replica used for discovery reads and analytics)
- 1x Redis instance (ElastiCache)
- S3 buckets: `pawmigos-public-media`, `pawmigos-private-kyc`

### 3.2 Staging

Single-container variants of each, sharing one small RDS instance.

### 3.3 Local Dev

Docker Compose with Postgres, Redis, MinIO (S3 local), and the API + workers.

---

## 4. API Layer

### 4.1 Framework

NestJS recommended for module system, dependency injection, and decorator-based routing that fits the domain module boundaries.

### 4.2 Request Lifecycle

1. Nginx/ALB terminates TLS, forwards to API
2. Middleware: request ID assignment, JWT verification (if required), rate limiting, i18n locale detection
3. Controller routes to module service
4. Service executes business logic, uses repositories for DB access
5. Response formatted via standard envelope

### 4.3 Standard Response Envelope

```typescript
type ApiResponse<T> = {
  success: boolean;
  data: T | null;
  error: { code: string; message: string; details?: object } | null;
};
```

### 4.4 Error Codes (catalog)

Errors organized by domain. Examples:

**Auth:** `AUTH_INVALID_OTP`, `AUTH_OTP_EXPIRED`, `AUTH_RATE_LIMITED`, `AUTH_TOKEN_INVALID`
**Booking:** `BOOKING_SLOT_UNAVAILABLE`, `BOOKING_COMPATIBILITY_BLOCKED`, `BOOKING_SLA_EXPIRED`, `BOOKING_DUPLICATE_IDEMPOTENCY`
**Payment:** `PAYMENT_VERIFICATION_FAILED`, `PAYMENT_ALREADY_PROCESSED`, `PAYMENT_SIGNATURE_INVALID`
**Compatibility:** `COMPAT_PET_TYPE_NOT_ACCEPTED`, `COMPAT_VACCINATION_RULE_FAIL`, `COMPAT_BREED_RESTRICTED` (one per rule code in section 8.3 of PRD)
**Validation:** `VALIDATION_ERROR` (with field-level details)

Full catalog maintained in `src/shared/errors/codes.ts`.

### 4.5 Detailed Endpoint Specifications

#### 4.5.1 `POST /v1/auth/send-otp`

**Request**
```json
{ "phone": "9876543210" }
```

**Response**
```json
{
  "success": true,
  "data": { "otp_session_id": "otp_sess_abc123" },
  "error": null
}
```

**Errors:** `AUTH_RATE_LIMITED`, `VALIDATION_ERROR`

---

#### 4.5.2 `POST /v1/auth/verify-otp`

**Request**
```json
{ "phone": "9876543210", "otp": "123456", "otp_session_id": "otp_sess_abc123" }
```

**Response**
```json
{
  "success": true,
  "data": {
    "token": "jwt_token",
    "refresh_token": "rt_...",
    "user": {
      "id": "user_1",
      "roles": ["parent"],
      "active_role": "parent",
      "parent_onboarding_completed": false,
      "provider_onboarding_completed": false,
      "preferred_language": "en"
    }
  },
  "error": null
}
```

---

#### 4.5.3 `POST /v1/bookings/check-compatibility`

**Request**
```json
{
  "service_id": "svc_1",
  "provider_id": "prov_1",
  "pet_ids": ["pet_1", "pet_2"],
  "booking_date": "2026-05-01"
}
```

**Response**
```json
{
  "success": true,
  "data": {
    "overall_result": "review_required",
    "pet_results": [
      {
        "pet_id": "pet_1",
        "result": "compatible",
        "flags": []
      },
      {
        "pet_id": "pet_2",
        "result": "review_required",
        "flags": [
          { "rule_code": "SPECIAL_NEEDS_REVIEW", "message": "Medical conditions require provider review" }
        ]
      }
    ],
    "price_preview": {
      "base_amount": 100000,
      "pet_surcharge_amount": 30000,
      "total_amount": 130000,
      "platform_fee_amount": 13000
    }
  },
  "error": null
}
```

---

#### 4.5.4 `POST /v1/bookings/hold-slot`

**Request**
```json
{
  "service_id": "svc_1",
  "provider_id": "prov_1",
  "availability_slot_id": "slot_1",
  "booking_date": "2026-05-01",
  "pet_ids": ["pet_1", "pet_2"],
  "idempotency_key": "client_generated_uuid"
}
```

**Response**
```json
{
  "success": true,
  "data": {
    "hold_id": "hold_abc",
    "held_until": "2026-04-23T10:10:00Z"
  },
  "error": null
}
```

**Errors:** `BOOKING_SLOT_UNAVAILABLE`, `BOOKING_COMPATIBILITY_BLOCKED`, `BOOKING_DUPLICATE_IDEMPOTENCY`

---

#### 4.5.5 `POST /v1/payments/create-order`

**Request**
```json
{ "hold_id": "hold_abc" }
```

**Response**
```json
{
  "success": true,
  "data": {
    "razorpay_order_id": "order_123",
    "amount_total": 130000,
    "currency": "INR",
    "razorpay_key_id": "rzp_live_..."
  },
  "error": null
}
```

---

#### 4.5.6 `POST /v1/payments/verify`

**Request**
```json
{
  "hold_id": "hold_abc",
  "razorpay_order_id": "order_123",
  "razorpay_payment_id": "pay_123",
  "razorpay_signature": "sig_..."
}
```

**Response**
```json
{
  "success": true,
  "data": {
    "booking": {
      "id": "book_1",
      "booking_reference": "PM-2026-000123",
      "status": "pending",
      "provider_response_due_at": "2026-04-23T10:40:00Z",
      "payment_status": "paid"
    }
  },
  "error": null
}
```

---

#### 4.5.7 `POST /v1/payments/webhook`

**Headers:** `X-Razorpay-Signature`

**Body:** Razorpay event payload

**Response:** `200 OK` (always, to acknowledge)

Processing:
1. Verify signature using webhook secret
2. Check event ID for idempotency (Redis SET with TTL)
3. Handle event: `payment.captured`, `payment.failed`, `refund.processed`, `refund.failed`
4. If `payment.captured` and no booking exists for hold, create booking (reconciliation path)

---

Remaining endpoints follow the same pattern. Full OpenAPI spec to be maintained in `/docs/openapi.yaml`.

---

## 5. Data Layer

### 5.1 Database Choice

PostgreSQL 15. Reasons: strong consistency, JSON(B) support for compatibility snapshots and policy snapshots, mature ecosystem.

### 5.2 Key Indexes

| Table | Index | Purpose |
|-------|-------|---------|
| users | `phone` unique | Login lookup |
| providers | `(city, provider_status, is_visible)` | Discovery |
| providers | `(rating_average DESC, response_rate DESC)` | Ranking |
| pets | `(user_id, is_active)` | User's pets lookup |
| bookings | `(user_id, status, created_at DESC)` | User booking list |
| bookings | `(provider_id, status, created_at DESC)` | Provider booking list |
| bookings | `(status, provider_response_due_at)` | SLA expiry query |
| bookings | `idempotency_key` unique | Idempotency |
| slot_holds | `(availability_slot_id, booking_date, status)` | Conflict check |
| slot_holds | `(held_until)` | Cleanup query |
| slot_holds | `idempotency_key` unique | Idempotency |
| payments | `razorpay_order_id` unique | Webhook lookup |
| payments | `razorpay_payment_id` unique | Webhook lookup |
| availability_slots | `(provider_id, is_active, day_of_week)` | Availability query |
| reviews | `(provider_id, status)` | Provider reviews |
| cancellation_events | `(actor_user_id, created_at)` | Abuse detection |
| analytics_events | `(event_name, occurred_at)` | Reporting |

### 5.3 Migrations

- Use a migration framework (e.g., Knex, TypeORM migrations, Prisma Migrate)
- Migrations forward-only; no rollback-in-production policy
- Every PR with schema change requires migration file

### 5.4 Transactions

**Booking creation** requires transaction that:
1. Checks SlotHold validity and status
2. Checks Payment status in Razorpay
3. Creates Booking and BookingPet rows
4. Marks SlotHold consumed
5. Creates initial Payment record (linked to booking)
6. Returns booking data

Use `SERIALIZABLE` isolation for this transaction. If conflict, retry up to 3 times.

### 5.5 Soft Deletes

Pets and UploadedMedia use `is_active` or `status` flags rather than row deletion. User deletion follows the 30-day soft → hard pattern.

---

## 6. Background Workers and Jobs

All workers run in the same codebase, distinct process.

### 6.1 SLA Expiry Worker

- Runs every 60 seconds
- Query: `SELECT id FROM bookings WHERE status = 'pending' AND provider_response_due_at < NOW() LIMIT 100`
- For each: transition to `expired`, release slot, trigger refund, send notification
- Each booking processed in own transaction; failure on one does not block others

### 6.2 SlotHold Cleanup Worker

- Runs every 60 seconds
- Query: `UPDATE slot_holds SET status = 'expired' WHERE status = 'active' AND held_until < NOW()`
- No notifications; silent expiry

### 6.3 Notification Dispatcher

- Queue-based (Redis list or BullMQ)
- Consumes notification jobs emitted by domain services
- Sends via MSG91
- Retry once on failure; on second failure, emit alert event

### 6.4 Refund Reconciliation Worker

- Runs every 5 minutes
- Checks pending refunds against Razorpay API
- Updates Payment record on status change

### 6.5 Account Purge Worker

- Runs daily at 03:00 IST
- Finds `soft_deleted` accounts past 30-day window
- Anonymizes PII, transitions to `permanently_deleted`

### 6.6 Analytics Event Processor

- Consumes raw events from Redis queue
- Writes to analytics_events table (batched)
- Optionally ships to external analytics (Mixpanel, PostHog) in Phase 2

---

## 7. External Integrations

### 7.1 Razorpay

**Capabilities used:**
- Orders API (create order)
- Payments API (verify)
- Refunds API (initiate, check status)
- Webhooks

**Keys stored in:** environment variables, never in code

**Webhook secret:** separate from API secret; used only for signature verification

### 7.2 Signzy

**Capabilities used:**
- Aadhaar eKYC OTP flow
- Face match

**Data flow:**
1. Provider initiates KYC → backend calls Signzy init
2. Signzy returns session handle; provider completes OTP + selfie in Signzy-hosted flow
3. Backend receives callback or polls for status
4. Store: masked reference, verification status, face match score

### 7.3 MSG91 (SMS)

- DLT-registered sender IDs for India
- Template-based messaging
- Delivery receipt webhook (optional Phase 2)

---

## 8. Payment Flow Sequence

```
Parent App          Backend              Razorpay            Provider
    │                   │                    │                   │
    │──check compat────▶│                    │                   │
    │◀──compat result───│                    │                   │
    │                   │                    │                   │
    │──hold slot───────▶│                    │                   │
    │                   │─[SlotHold row]     │                   │
    │◀──hold_id─────────│                    │                   │
    │                   │                    │                   │
    │──create order────▶│                    │                   │
    │                   │──create order─────▶│                   │
    │                   │◀──order_id─────────│                   │
    │◀──order details───│                    │                   │
    │                   │                    │                   │
    │──[Razorpay checkout; user pays]────────▶                   │
    │◀──payment_id + signature────────────────│                   │
    │                   │                    │                   │
    │──verify payment──▶│                    │                   │
    │                   │──verify via API───▶│                   │
    │                   │◀──captured─────────│                   │
    │                   │                    │                   │
    │                   │[TX: create Booking,                    │
    │                   │ consume SlotHold,                      │
    │                   │ create Payment record]                 │
    │                   │                    │                   │
    │                   │──SMS: new booking────────────────────▶│
    │◀──booking created─│                    │                   │
    │                   │                    │                   │
    │                   │◀──webhook captured─│                   │
    │                   │[reconcile / idempotent]                │
```

---

## 9. Booking Flow Sequence

Covers the full booking lifecycle post-creation.

```
State: pending
  ├─ Provider accepts within SLA → accepted
  ├─ Provider rejects → rejected + refund
  ├─ Parent cancels → cancelled + refund
  └─ Cron detects expiry → expired + refund

State: accepted
  ├─ Provider marks complete → completed
  ├─ Parent cancels (per policy) → cancelled + conditional refund
  ├─ Provider cancels → cancelled + full refund + abuse counter
  └─ Admin cancels → cancelled + admin-decided refund

State: completed
  ├─ Review eligibility opens
  ├─ 7-day window for dispute (pet safety can extend)
  └─ Dispute → disputed (overlay state)
```

---

## 10. Compatibility Engine Implementation

### 10.1 Module Structure

```
src/modules/compatibility/
  compatibility.service.ts       ← main entry point
  rules/
    pet-type.rule.ts
    pet-size.rule.ts
    vaccination.rule.ts
    heat-status.rule.ts
    medication.rule.ts
    aggression.rule.ts
    breed-restriction.rule.ts
    senior-pet.rule.ts
    special-needs.rule.ts
    escape-risk.rule.ts
    social-compatibility.rule.ts
    multi-pet-limit.rule.ts
  compatibility.types.ts
  compatibility.service.spec.ts
```

### 10.2 Rule Interface

```typescript
interface CompatibilityRule {
  code: string;
  evaluate(ctx: CompatibilityContext): RuleResult;
}

interface CompatibilityContext {
  pet: Pet;
  petCareProfile: PetCareProfile;
  provider: Provider;
  providerPreferences: ProviderAcceptancePreferences;
  service: Service;
  petCount: number;
}

interface RuleResult {
  code: string;
  outcome: 'pass' | 'review_required' | 'blocked';
  message: string;
}
```

### 10.3 Engine Flow

```typescript
evaluateForPet(ctx): PetCompatibilityResult {
  const results = rules.map(r => r.evaluate(ctx));
  const blocked = results.filter(r => r.outcome === 'blocked');
  const reviews = results.filter(r => r.outcome === 'review_required');
  
  const final_result =
    blocked.length > 0 ? 'blocked' :
    reviews.length > 0 ? 'review_required' :
    'compatible';
  
  return {
    pet_id: ctx.pet.id,
    final_result,
    rule_results: [...blocked, ...reviews], // only non-pass stored
    evaluated_at: new Date(),
  };
}
```

### 10.4 Aggregation for Multi-Pet

```typescript
aggregate(petResults): OverallResult {
  if (petResults.some(r => r.final_result === 'blocked')) return 'blocked';
  if (petResults.some(r => r.final_result === 'review_required')) return 'review_required';
  return 'compatible';
}
```

### 10.5 Performance

- All rules are pure functions over in-memory data
- Single DB round-trip fetches all context data before evaluation
- No caching needed in Phase 1

---

## 11. Slot Locking Implementation

### 11.1 SlotHold (Pre-Payment)

Database-backed. The SlotHold table IS the lock. Creation path:

```sql
-- Pseudo-SQL
BEGIN;
SELECT COUNT(*) FROM slot_holds
  WHERE availability_slot_id = ? 
    AND booking_date = ?
    AND status = 'active'
    AND held_until > NOW();

-- Also count active bookings on same slot+date
SELECT COUNT(*) FROM bookings
  WHERE availability_slot_id = ?
    AND booking_date = ?
    AND status IN ('pending', 'accepted');

-- If (holds + bookings) < slot_capacity:
INSERT INTO slot_holds (...) VALUES (...);
COMMIT;

-- Else:
ROLLBACK; -- return BOOKING_SLOT_UNAVAILABLE
```

Use `SELECT ... FOR UPDATE` on the availability_slot row to serialize conflicts.

### 11.2 Idempotency

- Unique constraint on `slot_holds.idempotency_key`
- On duplicate: return existing hold instead of error, if still active

### 11.3 Booking Slot Lock

Enforced implicitly by the booking row: any booking in `pending` or `accepted` on the same (slot, date) counts against capacity. No separate lock mechanism needed.

---

## 12. Notification System

### 12.1 Architecture

Queue-based. Domain services emit events; notification dispatcher consumes.

```
[Booking Service] → emits NotificationJob → [Redis Queue] → [Notification Dispatcher] → [MSG91]
```

### 12.2 Template Management

Templates stored in DB with language variants. MSG91 DLT template IDs mapped per template per language.

```typescript
interface NotificationTemplate {
  id: string;
  event_name: string;
  language: 'en' | 'hi' | 'gu';
  dlt_template_id: string;
  body: string; // with placeholders like {{booking_ref}}
}
```

### 12.3 Delivery Tracking

Phase 1: log handoff success/failure. Phase 2: consume MSG91 delivery webhooks.

---

## 13. Caching Strategy

Kept minimal in Phase 1.

| Data | Cache | TTL | Invalidation |
|------|-------|-----|--------------|
| Discovery provider list | Redis | 60s | Time-based only |
| Provider detail page | Redis | 30s | Time-based only |
| OTP session | Redis | 5min | On verify |
| Webhook idempotency keys | Redis | 24h | Time-based |
| Rate limit counters | Redis | 1h window | Time-based |

Cache-aside pattern. No write-through in Phase 1.

---

## 14. Security Architecture

### 14.1 Authentication

- OTP-based passwordless
- JWT access tokens, 30-day lifetime
- Refresh tokens stored server-side, 90-day lifetime
- JWT claims: `user_id`, `active_role`, `roles`, `iat`, `exp`

### 14.2 Authorization

Middleware-based role checks on every endpoint. Three role checks: `requireAuth`, `requireProviderRole`, `requireAdminRole`.

### 14.3 Sensitive Data Handling

- Aadhaar number never stored in plain form; only masked reference (last 4 digits) and Signzy vendor ID
- KYC documents in private S3 bucket with 1-hour signed URLs
- PII (name, phone, email) encrypted at rest (AES-256) at DB column level for specific fields, or rely on AWS RDS encryption at rest for baseline

### 14.4 Webhook Security

- Razorpay signature verification with webhook secret
- Invalid signature → 400 + log + Sentry alert

### 14.5 Rate Limiting

- Redis-backed sliding window
- Per-user, per-IP, per-endpoint as specified in PRD 6.4

### 14.6 Input Validation

- Schema validation (class-validator / Zod) on every request
- Parameterized queries via ORM (no raw SQL with user input)

### 14.7 Secrets Management

- AWS Secrets Manager or Parameter Store
- No secrets in code or Docker images
- Rotated quarterly

---

## 15. Deployment Architecture

### 15.1 AWS Resources

| Resource | Config |
|----------|--------|
| VPC | 10.0.0.0/16, 2 AZs (ap-south-1a, ap-south-1b) |
| ALB | Public-facing, TLS termination |
| ECS Fargate (API) | 2 tasks min, 6 max, 1 vCPU, 2GB each |
| ECS Fargate (Workers) | 1 task, 0.5 vCPU, 1GB |
| RDS PostgreSQL | db.t3.medium, Multi-AZ, encrypted, 100GB gp3 |
| ElastiCache Redis | cache.t3.small, 1 node |
| S3 Buckets | `pawmigos-public-media`, `pawmigos-private-kyc` |
| CloudWatch | Logs + basic metrics |
| Route 53 | `api.pawmigos.com`, `admin.pawmigos.com` |

### 15.2 CI/CD Pipeline

1. PR opened → GitHub Actions runs linting, unit tests, type checks
2. Merge to `main` → build Docker image, push to ECR, deploy to staging
3. Manual approval → deploy to production
4. Migrations run as ECS one-off task before API deploy

### 15.3 Rollback

- ECS maintains last 3 task definitions
- Rollback by reverting task definition
- Database migrations forward-only; requires forward-fix for regressions

---

## 16. Observability

### 16.1 Logging

- Structured JSON logs to CloudWatch
- Correlation ID per request (propagated through workers)
- Log levels: `error`, `warn`, `info`, `debug`
- PII (phone, email, Aadhaar) redacted at log formatter level

### 16.2 Metrics

Custom CloudWatch metrics:
- `booking.created` (count)
- `booking.accepted` (count)
- `booking.expired` (count)
- `booking.compatibility_blocked` (count)
- `payment.captured` (count)
- `payment.failed` (count)
- `sla_expiry_run_duration_ms`
- `api.latency_p95` (per endpoint)

### 16.3 Alerts

- API 5xx rate > 1% over 5 min → ops alert
- Booking creation failures > 5% over 10 min → ops alert
- Razorpay webhook signature failures > 0 → ops alert
- SLA expiry worker hasn't run in 5 min → ops alert
- DB CPU > 80% for 5 min → ops alert

### 16.4 Sentry

All unhandled exceptions. Release tagging for regression tracking.

---

## 17. Environment Configuration

| Variable | Example | Notes |
|----------|---------|-------|
| `NODE_ENV` | production | |
| `DATABASE_URL` | postgres://... | From Secrets Manager |
| `REDIS_URL` | redis://... | |
| `JWT_SECRET` | (random 256-bit) | From Secrets Manager |
| `RAZORPAY_KEY_ID` | rzp_live_... | |
| `RAZORPAY_KEY_SECRET` | ... | From Secrets Manager |
| `RAZORPAY_WEBHOOK_SECRET` | ... | From Secrets Manager |
| `SIGNZY_API_KEY` | ... | From Secrets Manager |
| `MSG91_AUTH_KEY` | ... | From Secrets Manager |
| `S3_PUBLIC_BUCKET` | pawmigos-public-media | |
| `S3_PRIVATE_BUCKET` | pawmigos-private-kyc | |
| `S3_REGION` | ap-south-1 | |
| `SENTRY_DSN` | https://... | |
| `APP_BASE_URL` | https://api.pawmigos.com | |
| `SLOT_HOLD_TTL_MINUTES` | 10 | Configurable |
| `BOOKING_SLA_MINUTES` | 30 | Configurable |
| `IDEMPOTENCY_KEY_TTL_HOURS` | 24 | Configurable |

---

## 18. Data Migration Strategy

### 18.1 Launch Strategy

Green field — no existing data migration. Seed data required:

- Admin user(s)
- Default acceptance preferences template (for new providers)
- SMS notification templates in all three languages

### 18.2 Seed Scripts

Located in `scripts/seed/`. Run as ECS one-off task post-deployment.

---

## 19. Scaling Considerations

### 19.1 What Does NOT Need Scaling in Phase 1

- API: 2-6 tasks handles Ahmedabad volume easily
- Database: t3.medium sufficient for first-year projections
- Workers: single worker handles all background jobs

### 19.2 Known Bottlenecks for Phase 2

- Discovery query on high-traffic becomes slow → denormalize ranking to a materialized view, refresh every 5 min
- SLA expiry scan becomes slow with millions of bookings → partition bookings table by month or by status
- Multi-city launch requires city-partitioned discovery cache
- Notification queue volume → move from Redis to SQS or Kafka

### 19.3 Horizontal Scale Path

API is stateless; scale horizontally via ECS auto-scaling. Workers use Redis for job coordination, so multiple worker instances can coexist; add idempotency guards on job handlers.

---

*End of Architecture Document*
