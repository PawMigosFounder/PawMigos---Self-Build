# PawMigos — Phase 1 Product Requirements Document

**Version:** 1.0 (Consolidated, Execution-Ready)
**Scope:** Ahmedabad launch, one-city marketplace
**Status:** Handoff-ready for engineering

---

## Table of Contents

1. Product Summary
2. Users and Roles
3. Phase 1 Scope
4. Locked Product Decisions
5. Data Model
6. API Contract Standards
7. API Surface
8. Compatibility Engine
9. Booking State Machine
10. Slot Locking and Hold Semantics
11. Payment Flow
12. Cancellation and Refund Handling
13. Provider Activation and Suspension
14. Pricing Rules
15. Multi-Pet Booking Rules
16. City and Rollout Logic
17. Review Moderation
18. Disputes
19. Notifications
20. Upload Limits and Storage
21. Account Deletion and Retention
22. Phone Number Change
23. Abuse Protection
24. Admin System
25. Non-Functional Requirements
26. Analytics Events
27. Accessibility and i18n
28. Security
29. Definition of Done

---

## 1. Product Summary

PawMigos is a trust-first, compatibility-aware, two-sided pet services marketplace for the Indian market. It is a controlled transaction system with structured booking, per-pet safety checks, platform-handled payments, and admin oversight.

It is not a directory or classifieds app.

**Phase 1 Objective:** Launch a functional, safe marketplace in Ahmedabad with verified providers, structured pet profiles, compatibility-driven booking, provider-controlled acceptance, platform-handled Razorpay payments, and admin moderation.

---

## 2. Users and Roles

### 2.1 Roles

- **Pet Parent** — books services for their pets
- **Provider** — offers services to pet parents
- **Admin** — internal operations

### 2.2 Multi-Role System

- One account per phone number
- Roles stored as an array: `parent`, `provider`
- A user may hold both `parent` and `provider` roles
- `admin` is a separate, internally-provisioned role; admins cannot self-register

### 2.3 Role Divergence (Mandatory)

**Flow**

1. OTP login
2. If new user, prompt: "Who are you using PawMigos as?" → `[Pet Parent]` or `[Service Provider]`
3. Selection triggers role-specific onboarding

**Backend response shape** (`/v1/auth/me`)

```json
{
  "roles": ["parent"],
  "active_role": "parent",
  "onboarding": {
    "parent_completed": true,
    "provider_completed": false
  }
}
```

### 2.4 Role Switching

- Available in Profile screen
- Switching to an un-onboarded role triggers that role's onboarding
- Active role governs which dashboard surfaces are visible

---

## 3. Phase 1 Scope

### In Scope

- OTP authentication
- Pet parent onboarding and multi-pet management
- Provider onboarding with Aadhaar / government ID KYC
- Provider acceptance preferences (restrictions)
- Service creation with configurable pricing
- Availability slot creation
- Marketplace discovery (Ahmedabad only)
- Deterministic compatibility engine (per pet)
- Booking engine with slot locking, SLA expiry, state machine
- Platform-handled payments via Razorpay
- Provider-defined cancellation policies
- SMS notifications
- Reviews with provider challenge and admin moderation
- Disputes (structured)
- Admin panel
- Multi-pet bookings (up to 3 pets per booking)
- Three-language support (English, Hindi, Gujarati)

### Out of Scope (Phase 2+)

- In-app chat
- Push notifications
- Wallets and stored value
- Insurance
- Split-service or multi-service bookings
- Mixed-pet-household bookings (pets from different user accounts in one booking)
- Automated GST invoicing within the app
- Multi-city expansion

---

## 4. Locked Product Decisions

These decisions are final for Phase 1 and govern all implementation.

| # | Area | Decision |
|---|------|----------|
| 4.1 | Payment model | Platform-handled via Razorpay |
| 4.2 | Payment sequence | Booking intent first → slot held → payment → booking created as `pending` only after payment verification |
| 4.3 | Provider activation | Auto-active on completion of onboarding + KYC + at least one service + at least one slot + cancellation policy |
| 4.4 | Admin provisioning | Manual, internal only |
| 4.5 | Service pricing | Provider-configurable: flat, hourly, per day, with optional per-pet surcharge |
| 4.6 | Per-pet surcharge application | Applied to additional pets beyond the first |
| 4.7 | Availability model | Fixed slots created by provider |
| 4.8 | Cancellation policy | Provider-defined; platform displays but does not auto-enforce refunds in Phase 1 |
| 4.9 | Dispute types | Payment, service quality, provider cancellation, pet safety incident |
| 4.10 | Provider suspension | All pending and accepted future bookings auto-cancel; provider hidden from discovery |
| 4.11 | City scope | Ahmedabad only; other cities see "Coming to your city soon" |
| 4.12 | Phone number change | Via dual OTP (current + new) |
| 4.13 | Review moderation | Provider may challenge; admin may remove |
| 4.14 | Language | English, Hindi, Gujarati |
| 4.15 | Account deletion | Soft-delete with 30-day recovery window |
| 4.16 | SLA start | When notification is successfully handed off to SMS provider |
| 4.17 | Ranking priority | verified > rating > response rate > recent activity |
| 4.18 | Multi-pet booking | Up to 3 pets per booking, same household, same provider, same service, same slot |
| 4.19 | Slot hold during payment | 10 minutes |
| 4.20 | Idempotency key validity | 24 hours |
| 4.21 | KYC retry | Up to 3 attempts, 30-minute cooldown between failures |
| 4.22 | GST | Prices displayed are final payable; compliance handled operationally outside app |

---

## 5. Data Model

All monetary amounts stored as integers in paise.

### 5.1 User

Represents the root authenticated account.

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| phone | string unique required | |
| phone_verified | boolean required | |
| name | string | nullable until onboarding |
| city | string | nullable until onboarding |
| roles | string array required | `parent`, `provider`, `admin` |
| active_role | enum | nullable |
| parent_onboarding_completed | boolean | default false |
| provider_onboarding_completed | boolean | default false |
| profile_photo_url | string | nullable |
| preferred_language | enum(en, hi, gu) | default en |
| account_status | enum | `active`, `soft_deleted`, `permanently_deleted`, `suspended` |
| soft_deleted_at | timestamp | nullable |
| scheduled_purge_at | timestamp | nullable |
| created_at | timestamp | |
| updated_at | timestamp | |

**Relationships**

- 1-to-many with Pet
- 1-to-1 with Provider (when user holds provider role)
- 1-to-many with Booking (as parent)
- 1-to-many with Review (authored)
- 1-to-many with Dispute (raised)
- 1-to-many with UploadedMedia

### 5.2 Provider

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| user_id | FK users, unique, required | |
| display_name | string required | |
| business_name | string | nullable |
| bio | text | nullable |
| city | string required | |
| is_visible | boolean | default false |
| provider_status | enum | `draft`, `pending_kyc`, `active`, `suspended`, `deactivated` |
| verification_status | enum | `not_started`, `pending`, `verified`, `failed` |
| govt_id_masked_reference | string | nullable |
| kyc_vendor_ref_id | string | nullable |
| face_match_score | decimal | nullable |
| kyc_attempts_count | integer | default 0 |
| kyc_last_attempt_at | timestamp | nullable |
| rating_average | decimal | default 0 |
| rating_count | integer | default 0 |
| response_rate | decimal | default 0 |
| recent_activity_at | timestamp | nullable |

### 5.3 ProviderAcceptancePreferences

Inputs to the compatibility engine. One row per provider.

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| provider_id | FK providers, unique, required | |
| accepts_dogs | boolean | default true |
| accepts_cats | boolean | default true |
| accepts_other_pets | boolean | default false |
| max_pet_size | enum(small, medium, large, giant) | required |
| accepts_unvaccinated_pets | boolean | default false |
| accepts_pets_in_heat | boolean | default false |
| accepts_medication_cases | boolean | default false |
| accepts_aggressive_or_reactive_pets | boolean | default false |
| breed_restrictions | string array | default empty |
| accepts_senior_pets | enum(yes, no, review_required) | default yes |
| special_needs_policy | enum(yes, no, review_required) | default review_required |
| secure_space_available | boolean | default true |
| escape_risk_policy | enum(accept, review_required, block) | default review_required |
| supports_multi_pet_booking_default | boolean | default false |
| max_pets_per_booking | integer | default 1, max 3 in Phase 1 |

### 5.4 Pet

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| user_id | FK users, required | |
| name | string required | |
| type | enum(dog, cat, other) required | |
| breed | string required | |
| age_group | enum(puppy_kitten, young, adult, senior) required | |
| sex | enum(male, female, unknown) required | |
| weight_range | enum(small, medium, large, giant) required | |
| neutered_or_spayed | boolean | nullable |
| photo_url | string | nullable |
| care_profile_completed | boolean | default false |
| is_active | boolean | default true |

### 5.5 PetCareProfile

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| pet_id | FK pets, unique, required | |
| vaccination_status | enum(up_to_date, partial, not_up_to_date, unknown) | |
| rabies_vaccinated | boolean | nullable |
| medical_conditions | text | nullable |
| medication_required | boolean | default false |
| medication_instructions | text | nullable |
| allergies | text | nullable |
| female_in_heat_currently | boolean | nullable |
| pregnant | boolean | nullable |
| friendly_with_dogs | boolean | nullable |
| friendly_with_cats | boolean | nullable |
| friendly_with_children | boolean | nullable |
| bite_history | boolean | nullable |
| aggression_history | boolean | nullable |
| separation_anxiety | boolean | nullable |
| crate_trained | boolean | nullable |
| escape_risk | boolean | nullable |
| food_type | string | nullable |
| feeding_schedule | string | nullable |
| dietary_restrictions | text | nullable |
| special_handling_notes | text | nullable |
| emergency_contact_name | string | nullable |
| emergency_contact_phone | string | nullable |

### 5.6 Service

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| provider_id | FK providers, required | |
| category | enum(grooming, boarding, training, sitting, walking, other) required | |
| title | string required | |
| description | text required | |
| pricing_type | enum | `flat`, `hourly`, `per_day`, `flat_plus_per_pet`, `hourly_plus_per_pet`, `per_day_plus_per_pet` |
| base_price | integer (paise) required | |
| per_pet_surcharge | integer (paise) | nullable; required if pricing_type includes per_pet |
| duration_minutes | integer | required for flat/hourly; nullable for per_day |
| is_active | boolean | default true |
| supports_multi_pet_booking | boolean | default false |
| requires_pet_profile | boolean | default true |
| requires_care_profile | boolean | default false |

### 5.7 ProviderAvailabilitySlot

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| provider_id | FK providers, required | |
| service_id | FK services, nullable (common slot) or required (service-specific) | |
| day_of_week | enum(mon, tue, wed, thu, fri, sat, sun) required | |
| start_time | time required | |
| end_time | time required | |
| slot_capacity | integer | default 1 |
| is_active | boolean | default true |

**Rules**

- No overlapping active slots for the same provider-service context
- `start_time < end_time`
- Default slot_capacity is 1; values >1 only allowed for services where it makes sense (training, daycare)

### 5.8 Booking

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| booking_reference | string unique required | |
| user_id | FK users, required | |
| provider_id | FK providers, required | |
| service_id | FK services, required | |
| availability_slot_id | FK provider_availability_slots, required | |
| booking_date | date required | |
| status | enum | see state machine |
| overall_compatibility_result | enum(compatible, review_required, blocked) | evaluated at booking attempt |
| provider_response_due_at | timestamp | nullable |
| provider_notification_sent_at | timestamp | nullable |
| price_base_amount | integer required | |
| price_pet_surcharge_amount | integer | default 0 |
| price_total_amount | integer required | |
| platform_fee_amount | integer required | |
| provider_payout_amount | integer required | |
| payment_status | enum | see Payment Flow |
| cancellation_initiated_by | enum(parent, provider, admin) | nullable |
| cancellation_reason_code | string | nullable |
| cancellation_policy_snapshot | JSON | required |
| idempotency_key | string unique required | |
| created_at | timestamp | |
| updated_at | timestamp | |

**Price calculation (single source of truth)**

```
price_base_amount        = service.base_price × duration_multiplier
price_pet_surcharge_amount = service.per_pet_surcharge × max(0, pet_count - 1)
price_total_amount       = price_base_amount + price_pet_surcharge_amount
platform_fee_amount      = round(price_total_amount × 0.10)
provider_payout_amount   = price_total_amount − platform_fee_amount
```

`duration_multiplier` is 1 for flat; hours selected for hourly; days selected for per_day.

### 5.9 BookingPet (Join Table)

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| booking_id | FK bookings, required | |
| pet_id | FK pets, required | |
| compatibility_result | enum(compatible, review_required, blocked) required | |
| compatibility_snapshot | JSON required | see Compatibility Engine |

**Constraint:** unique (booking_id, pet_id)

### 5.10 Payment

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| booking_id | FK bookings, unique, required | |
| razorpay_order_id | string unique required | |
| razorpay_payment_id | string unique | nullable |
| razorpay_signature | string | nullable |
| amount_total | integer required | |
| platform_fee_amount | integer required | |
| provider_payout_amount | integer required | |
| currency | string | default INR |
| status | enum | `created`, `authorized`, `captured`, `failed`, `refund_pending`, `refunded`, `partially_refunded`, `disputed` |
| paid_at | timestamp | nullable |
| refund_requested_at | timestamp | nullable |
| refund_completed_at | timestamp | nullable |

### 5.11 SlotHold

Temporary slot reservations during payment. TTL: 10 minutes.

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| user_id | FK users, required | |
| provider_id | FK providers, required | |
| service_id | FK services, required | |
| availability_slot_id | FK provider_availability_slots, required | |
| booking_date | date required | |
| pet_ids | UUID array required | |
| idempotency_key | string unique required | |
| held_until | timestamp required | |
| status | enum(active, consumed, expired, released) | default active |
| created_at | timestamp | |

### 5.12 ProviderCancellationPolicy

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| provider_id | FK providers, unique, required | |
| free_cancellation_hours | integer | nullable |
| late_cancellation_penalty_note | text | nullable |
| no_show_policy_note | text | nullable |
| policy_display_text | text required | |

### 5.13 Review

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| booking_id | FK bookings, unique, required | |
| user_id | FK users, required | |
| provider_id | FK providers, required | |
| rating | integer required (1–5) | |
| review_text | text | nullable |
| status | enum(visible, challenged, removed_by_admin) | default visible |
| provider_challenge_reason | text | nullable |
| admin_removal_reason | text | nullable |
| admin_review_due_at | timestamp | nullable |

**Rules**

- Rating aggregates update on creation and on admin removal
- Challenge alone does not affect aggregate
- Admin SLA: 72 hours from challenge

### 5.14 Dispute

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| booking_id | FK bookings, required | |
| raised_by_user_id | FK users, required | |
| provider_id | FK providers, required | |
| dispute_type | enum(payment, service_quality, provider_cancellation, pet_safety_incident) required | |
| description | text required | |
| status | enum(open, under_review, resolved, closed) required | |
| resolution_summary | text | nullable |

### 5.15 UploadedMedia

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| user_id | FK users, required | |
| linked_entity_type | enum(user, pet, provider, booking, dispute, review) required | |
| linked_entity_id | UUID required | |
| media_type | enum(image, document) required | |
| mime_type | string required | |
| file_size_bytes | integer required | |
| storage_url | string required | |
| status | enum(active, soft_deleted) | default active |

### 5.16 AdminAuditLog

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| admin_user_id | FK users, required | |
| action_type | string required | |
| target_entity_type | string required | |
| target_entity_id | UUID required | |
| details_json | JSON required | |
| created_at | timestamp | |

### 5.17 CancellationEvent

Audit log for cancellations, used for abuse detection.

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| booking_id | FK bookings, required | |
| actor_user_id | FK users, required | |
| actor_role | enum(parent, provider, admin) required | |
| reason_code | string required | |
| created_at | timestamp | |

### 5.18 AnalyticsEvent

| Field | Type | Notes |
|-------|------|-------|
| id | UUID PK | |
| event_name | string required | |
| user_id | FK users, nullable | |
| provider_id | FK providers, nullable | |
| booking_id | FK bookings, nullable | |
| properties_json | JSON | |
| occurred_at | timestamp required | |

---

## 6. API Contract Standards

### 6.1 Response Envelope

**Success**

```json
{ "success": true, "data": { ... }, "error": null }
```

**Error**

```json
{
  "success": false,
  "data": null,
  "error": { "code": "BOOKING_CONFLICT", "message": "Selected slot is no longer available", "details": {} }
}
```

### 6.2 Authentication

- All non-auth endpoints require bearer token (JWT)
- JWT includes `user_id`, `active_role`, `iat`, `exp`
- Token lifetime: 30 days with refresh flow
- Admin endpoints require `admin` role claim

### 6.3 Versioning

- URI versioning: `/v1/...`
- Breaking changes require new version

### 6.4 Rate Limits

- OTP send: 5 per phone per hour
- OTP verify: 10 per session
- Booking create: 5 per user per hour
- General API: 100 requests per minute per user

---

## 7. API Surface

See **Section 4 of the Architecture document** for the full endpoint catalog with request/response schemas. Below is the summary grouped by domain.

**Auth**

- `POST /v1/auth/send-otp`
- `POST /v1/auth/verify-otp`
- `GET /v1/auth/me`
- `POST /v1/users/select-role`
- `POST /v1/users/change-phone/initiate`
- `POST /v1/users/change-phone/confirm`
- `POST /v1/auth/refresh`

**Parent**

- `POST /v1/users/parent-onboarding`
- `GET /v1/users/me`
- `PATCH /v1/users/me`

**Pets**

- `POST /v1/pets`
- `GET /v1/pets`
- `GET /v1/pets/{id}`
- `PATCH /v1/pets/{id}`
- `PUT /v1/pets/{id}/care-profile`
- `POST /v1/pets/{id}/archive`

**Provider onboarding**

- `POST /v1/providers/onboarding`
- `POST /v1/providers/kyc/init`
- `POST /v1/providers/kyc/complete`
- `PUT /v1/providers/acceptance-preferences`
- `PUT /v1/providers/cancellation-policy`

**Services**

- `POST /v1/providers/services`
- `GET /v1/providers/services`
- `PATCH /v1/providers/services/{id}`
- `DELETE /v1/providers/services/{id}`

**Availability**

- `POST /v1/providers/availability-slots`
- `GET /v1/providers/availability-slots`
- `PATCH /v1/providers/availability-slots/{id}`
- `DELETE /v1/providers/availability-slots/{id}`

**Discovery**

- `GET /v1/providers?city={city}&category={category}&sort=default`
- `GET /v1/providers/{id}`
- `GET /v1/providers/{id}/availability?date={date}`

**Bookings**

- `POST /v1/bookings/check-compatibility` — pre-flight compatibility check
- `POST /v1/bookings/hold-slot` — create SlotHold before payment
- `POST /v1/bookings` — create booking after payment verification
- `GET /v1/bookings`
- `GET /v1/bookings/{id}`
- `POST /v1/bookings/{id}/accept`
- `POST /v1/bookings/{id}/reject`
- `POST /v1/bookings/{id}/cancel`
- `POST /v1/bookings/{id}/complete`

**Payments**

- `POST /v1/payments/create-order`
- `POST /v1/payments/verify`
- `POST /v1/payments/webhook` (public, signature-verified)

**Reviews**

- `POST /v1/reviews`
- `GET /v1/reviews?provider_id={id}`
- `POST /v1/reviews/{id}/challenge`

**Disputes**

- `POST /v1/disputes`
- `GET /v1/disputes`

**Admin**

- `GET /v1/admin/providers`
- `POST /v1/admin/providers/{id}/suspend`
- `POST /v1/admin/providers/{id}/reinstate`
- `GET /v1/admin/bookings`
- `GET /v1/admin/disputes`
- `PATCH /v1/admin/disputes/{id}`
- `POST /v1/admin/reviews/{id}/remove`

---

## 8. Compatibility Engine

Deterministic, per-pet evaluation. Runs at every booking attempt.

### 8.1 Output Types per Pet

- `compatible` — all hard rules pass, no review triggers
- `review_required` — pet raises a review flag but no hard fail
- `blocked` — at least one hard rule fails

### 8.2 Overall Booking Result

- If **any pet = blocked** → booking blocked, cannot proceed
- If **any pet = review_required** (and none blocked) → booking marked `review_required`, user must acknowledge before proceeding; provider sees flags
- If **all pets = compatible** → booking proceeds normally

### 8.3 Rule Table

| # | Condition | Outcome | Reason Code |
|---|-----------|---------|-------------|
| 1 | Pet type not in provider's accepted types | blocked | PET_TYPE_NOT_ACCEPTED |
| 2 | Pet weight_range exceeds provider.max_pet_size | blocked | PET_SIZE_NOT_ACCEPTED |
| 3 | Pet vaccination not up-to-date AND provider.accepts_unvaccinated_pets=false | blocked | VACCINATION_RULE_FAIL |
| 4 | Pet female_in_heat_currently=true AND provider.accepts_pets_in_heat=false | blocked | HEAT_STATUS_NOT_ACCEPTED |
| 5 | Pet medication_required=true AND provider.accepts_medication_cases=false | blocked | MEDICATION_CASE_NOT_ACCEPTED |
| 6 | Pet aggression_history=true AND provider.accepts_aggressive_or_reactive_pets=false | blocked | AGGRESSION_RULE_FAIL |
| 7 | Pet breed in provider.breed_restrictions | blocked | BREED_RESTRICTED |
| 8 | Pet age_group=senior AND provider.accepts_senior_pets=no | blocked | SENIOR_PET_NOT_ACCEPTED |
| 9 | Pet age_group=senior AND provider.accepts_senior_pets=review_required | review_required | SENIOR_PET_REVIEW |
| 10 | Pet medical_conditions present AND provider.special_needs_policy=no | blocked | SPECIAL_NEEDS_NOT_ACCEPTED |
| 11 | Pet medical_conditions present AND provider.special_needs_policy=review_required | review_required | SPECIAL_NEEDS_REVIEW |
| 12 | Pet escape_risk=true AND provider.escape_risk_policy=block | blocked | ESCAPE_RISK_BLOCKED |
| 13 | Pet escape_risk=true AND provider.escape_risk_policy=review_required | review_required | ESCAPE_RISK_REVIEW |
| 14 | Pet friendly_with_dogs=null AND provider has existing dogs | review_required | SOCIAL_COMPATIBILITY_UNKNOWN |
| 15 | pet_count > service.supports_multi_pet_booking limit OR > provider.max_pets_per_booking | blocked | MULTI_PET_NOT_SUPPORTED |
| 16 | All above pass, no review flags | compatible | OK |

### 8.4 Compatibility Snapshot Shape

Stored in `BookingPet.compatibility_snapshot`:

```json
{
  "pet_id": "pet_1",
  "provider_id": "prov_1",
  "service_id": "svc_1",
  "evaluated_at": "2026-04-23T10:00:00Z",
  "final_result": "review_required",
  "rule_results": [
    { "rule_code": "PET_TYPE_NOT_ACCEPTED", "outcome": "pass", "message": "Dog accepted" },
    { "rule_code": "SPECIAL_NEEDS_REVIEW", "outcome": "review_required", "message": "Medical conditions require provider review" }
  ]
}
```

### 8.5 Evaluation Order

Rules are evaluated top-to-bottom. On first `blocked` outcome, evaluation **continues** to collect all applicable flags (for UX transparency), but final result remains `blocked`.

---

## 9. Booking State Machine

### 9.1 States

`pending` → `accepted` | `rejected` | `expired` | `cancelled`
`accepted` → `cancelled` | `completed` | `disputed`
`completed` → `disputed`

### 9.2 Transitions

| From | To | Trigger | Conditions | Side Effects |
|------|------|---------|------------|--------------|
| (new) | pending | Booking created after payment verified | SlotHold valid, payment captured, compatibility not blocked, provider notification handed off | Persist booking; set `provider_response_due_at = notification_sent_at + 30min`; mark SlotHold consumed; lock slot |
| pending | accepted | Provider accepts | Provider owns booking; booking not expired; slot still valid | Notify parent; slot remains reserved |
| pending | rejected | Provider rejects | Provider owns booking | Release slot; notify parent; trigger refund flow |
| pending | expired | System cron detects `provider_response_due_at < now` | Status still pending | Release slot; notify parent; trigger refund flow |
| pending | cancelled | Parent cancels pre-acceptance | Parent owns booking | Release slot; notify provider; trigger refund flow; log CancellationEvent |
| accepted | cancelled | Parent, provider, or admin cancels | Actor authorized | Apply policy snapshot; trigger refund per policy; notify counterparty; log CancellationEvent |
| accepted | completed | Provider marks complete OR admin-assisted completion | Booking date passed | Enable review eligibility; log completion |
| accepted | disputed | Dispute raised | Valid dispute type | Create admin queue item; keep booking state for record |
| completed | disputed | Dispute raised post-completion | Within dispute window | Create admin queue item |

### 9.3 SLA Expiry Execution

- Scheduled worker runs every 60 seconds
- Queries `SELECT * FROM bookings WHERE status='pending' AND provider_response_due_at < NOW()`
- Transitions each to `expired` in a single transaction per booking
- Triggers refund flow for each
- Notification retry policy: immediate retry once on SMS handoff failure; on second failure, raise ops alert and leave booking in pre-pending state (SlotHold still valid, refund user)

### 9.4 Idempotency

- Every booking create request requires client-generated UUID `idempotency_key`
- Key is valid for 24 hours
- During validity, duplicate requests return the original result
- After expiry, a new attempt requires a new key
- Key stored on both SlotHold and Booking

---

## 10. Slot Locking and Hold Semantics

### 10.1 Two-Tier Locking Model

**SlotHold (pre-payment)**
- Created when user initiates booking intent
- TTL: 10 minutes
- Prevents other users from holding/booking the same (provider, slot, date) during payment
- Released on: payment success (becomes Booking), payment failure, user abandonment, TTL expiry

**Booking Slot Lock (post-payment)**
- Created when Booking moves to `pending`
- Held through `pending` and `accepted` states
- Released on: `rejected`, `expired`, `cancelled`

### 10.2 Conflict Resolution

- First valid SlotHold wins
- Second user hitting the same slot during active hold sees "This slot is currently being booked; please try again in a few minutes"
- Slot capacity >1 allows concurrent holds up to capacity

### 10.3 Race Condition on Simultaneous Payment

- If two users somehow both attempt payment for the same slot (capacity=1), first successful Razorpay capture wins
- Second user's payment is auto-refunded; booking creation fails with `SLOT_NO_LONGER_AVAILABLE`
- This is rare because SlotHold prevents it, but the system must handle it

---

## 11. Payment Flow

### 11.1 Locked Sequence

1. User selects provider, service, pet(s), slot, date
2. Client calls `POST /v1/bookings/check-compatibility` — returns compatibility result per pet
3. If not blocked, client calls `POST /v1/bookings/hold-slot` — creates SlotHold, returns `hold_id`
4. Client calls `POST /v1/payments/create-order` with `hold_id` — creates Razorpay order
5. User completes payment in Razorpay checkout
6. Client calls `POST /v1/payments/verify` with Razorpay payment ID + signature
7. Backend verifies signature, confirms capture via Razorpay API
8. Backend creates Booking in `pending`, consumes SlotHold, sends provider notification
9. Webhook from Razorpay provides async source of truth; reconciles if client verify is missed

### 11.2 Source of Truth

Backend payment verification + Razorpay webhook. Client-reported success is never authoritative.

### 11.3 Webhook Handling

- Endpoint: `POST /v1/payments/webhook`
- Signature verification using Razorpay webhook secret mandatory; invalid signature → reject with 400, log
- Processes: `payment.captured`, `payment.failed`, `refund.processed`, `refund.failed`
- Idempotent via Razorpay event ID
- On `payment.captured`, if Booking doesn't exist yet (client didn't call verify), webhook triggers booking creation from the SlotHold

### 11.4 Payment Status Lifecycle

```
not_started → pending → authorized → paid
                     ↘ failed
paid → refund_pending → refunded | partially_refunded
paid → payment_disputed
```

### 11.5 Refund Triggers

Automatic refund initiated on:
- Provider rejection of `pending` booking
- SLA expiry of `pending` booking
- Parent cancellation of `pending` booking (pre-acceptance)
- Cancellation per provider policy (if free-cancellation window applies)
- Admin resolution of dispute favoring parent

Refund status must be trackable in Payment entity and surfaced to parent in the booking detail screen.

### 11.6 Platform Fee

- 10% of `price_total_amount`
- Calculated at booking creation, stored on Booking
- Displayed to both parent and provider
- Payout to provider in Phase 1 handled operationally; not automated

### 11.7 GST and Tax

- Phase 1: prices shown are final payable amounts
- Tax treatment handled operationally outside the app
- Payment records retain invoice-ready fields for future compliance

---

## 12. Cancellation and Refund Handling

### 12.1 Provider Policy Requirement

Every provider must define a cancellation policy before activation. Policy fields: `free_cancellation_hours`, `late_cancellation_penalty_note`, `no_show_policy_note`, `policy_display_text`.

### 12.2 Policy Snapshot

At booking creation, the current provider policy is copied into `booking.cancellation_policy_snapshot`. Subsequent policy changes do not affect existing bookings.

### 12.3 Display Points

Policy is displayed:
- On service detail page
- Before booking confirmation
- In booking detail view
- At cancellation confirmation step

### 12.4 Cancellation UX

When user cancels, UI must show:
- Full policy snapshot
- Whether refund is expected, pending review, or not guaranteed
- Consent checkbox before final cancellation

### 12.5 Enforcement in Phase 1

- Informational policy display is automatic
- Refund execution is manual review by admin for disputed cases
- Automated refund only for pre-acceptance cancellations (rejected, expired, parent-cancel-before-accept)

### 12.6 Abuse Thresholds

| Actor | Threshold | Window | Action |
|-------|-----------|--------|--------|
| Parent | 3 cancellations | 30 days rolling | Flag account for admin review |
| Provider | 2 provider-initiated cancellations | 30 days rolling | Flag provider; reduce ranking weight |

Flags are persistent until reviewed by admin.

---

## 13. Provider Activation and Suspension

### 13.1 Activation Criteria (all required)

- Provider onboarding form complete
- KYC verified (`verification_status = verified`)
- At least one active service
- At least one active availability slot
- Cancellation policy defined
- Acceptance preferences defined

On meeting all criteria: `provider_status = active`, `is_visible = true`. No admin approval required.

### 13.2 KYC Retry Policy

- Max 3 attempts
- 30-minute cooldown between failures
- After 3 failures: `provider_status = kyc_failed_manual_review`; admin intervention required

### 13.3 Suspension Side Effects

On admin suspension:
- `provider_status = suspended`
- `is_visible = false`
- All `pending` bookings auto-cancelled, refunded
- All `accepted` future bookings auto-cancelled, refunded
- Affected parents notified with reason
- Admin audit log entry created
- Provider cannot accept new bookings

### 13.4 Reinstatement

- Admin action only
- On reinstatement, provider returns to `active` (assuming other activation criteria still hold)

---

## 14. Pricing Rules

### 14.1 Pricing Types

| Type | Calculation |
|------|-------------|
| flat | `base_price` |
| hourly | `base_price × hours_selected` |
| per_day | `base_price × days_selected` |
| flat_plus_per_pet | `base_price + per_pet_surcharge × max(0, pet_count − 1)` |
| hourly_plus_per_pet | `(base_price × hours) + per_pet_surcharge × max(0, pet_count − 1)` |
| per_day_plus_per_pet | `(base_price × days) + per_pet_surcharge × max(0, pet_count − 1)` |

### 14.2 Surcharge Application

Per-pet surcharge applies to **additional pets beyond the first**. First pet is covered by base price.

Example: boarding base ₹1,000/night, surcharge ₹300/pet, 3 pets, 1 night
→ `1000 + 300 + 300 = ₹1,600`

### 14.3 Duration Blocking

- Non-per-day services: `duration_minutes` determines slot occupancy
- A 2-hour grooming service blocks the full 2-hour slot
- Per-day services: booking_date determines block; slot capacity is day-level

---

## 15. Multi-Pet Booking Rules

### 15.1 Constraints

- Maximum 3 pets per booking in Phase 1
- All pets must belong to the same user account
- All pets use the same service, same slot, same date
- Service must have `supports_multi_pet_booking = true`
- Provider must have `max_pets_per_booking ≥ pet_count`
- All selected pets must have `care_profile_completed = true` if service requires it

### 15.2 Compatibility Evaluation

- Runs independently per pet
- Results stored per pet in `BookingPet.compatibility_snapshot`
- Overall booking result aggregates: any blocked → blocked; any review_required → review_required; all compatible → compatible

### 15.3 Pricing

Calculated per section 14 with `pet_count` equal to the number of pets in the booking.

### 15.4 Provider View

Provider sees all pets in the booking with:
- Each pet's care profile
- Each pet's compatibility result and flags
- Aggregate price breakdown

---

## 16. City and Rollout Logic

### 16.1 Phase 1 City

Ahmedabad only.

### 16.2 City Selection UX

- Controlled dropdown during parent onboarding
- Ahmedabad users: full marketplace access
- Non-Ahmedabad users: account creation allowed, browsing disabled, booking disabled, shown "Coming to your city soon"

### 16.3 Provider City

- Providers in any city can complete onboarding
- Only Ahmedabad providers are `is_visible = true` in discovery
- Non-Ahmedabad providers remain in `draft` or `active` but invisible

---

## 17. Review Moderation

### 17.1 Review Creation

- Only after booking is `completed`
- Only by the parent tied to the booking
- One review per booking
- Rating required (1–5); text optional

### 17.2 Challenge Flow

- Provider may challenge via `POST /v1/reviews/{id}/challenge`
- Reason text required
- Challenge does not auto-hide review
- Challenge creates an admin queue item with `admin_review_due_at = now + 72h`
- Provider is notified of final outcome

### 17.3 Admin Moderation

- Admin may: keep review, remove review, request more context from provider
- Removal reason logged in audit log and on the review
- On removal, provider rating aggregates recalculate excluding the removed review

### 17.4 Rating Aggregation

- `rating_average` and `rating_count` on Provider update on:
  - New review creation
  - Admin removal of a review
- Challenge alone does not affect aggregate until admin acts

---

## 18. Disputes

### 18.1 Dispute Types

- `payment` — amount issues, failed refunds
- `service_quality` — poor service
- `provider_cancellation` — unfair provider cancellation
- `pet_safety_incident` — injury, neglect, safety concern

### 18.2 Dispute Creation

- Parent may raise dispute from booking detail
- Description required
- Auto-creates admin queue item
- For `pet_safety_incident`, admin is alerted with high priority

### 18.3 Admin Resolution

- Admin may update status: `under_review`, `resolved`, `closed`
- Resolution summary required on close
- Admin may trigger refund as part of resolution

---

## 19. Notifications

### 19.1 Channel

SMS only in Phase 1.

### 19.2 Events Triggering SMS

| Event | Recipient |
|-------|-----------|
| OTP | User |
| Booking created (pending) | Provider |
| Booking accepted | Parent |
| Booking rejected | Parent |
| Booking expired | Parent |
| Booking cancelled by parent | Provider |
| Booking cancelled by provider | Parent |
| Booking cancelled by admin | Parent and Provider |
| Booking completed | Parent |
| Refund processed | Parent |
| Dispute raised | Provider |
| Review challenge outcome | Provider |

### 19.3 Delivery Semantics

- SLA starts at successful handoff to SMS provider
- On handoff failure: immediate retry once
- On second failure: ops alert, booking does not proceed to `pending`, SlotHold remains, user sees "We're experiencing a delay. Please try again shortly."

---

## 20. Upload Limits and Storage

### 20.1 Allowed Types

- Images: jpg, jpeg, png, webp
- Documents: pdf

### 20.2 Size Limits

- Profile, pet, provider images: 5 MB
- Documents: 10 MB

### 20.3 Validation

- MIME type validation server-side
- File size validation server-side
- Sensitive media (KYC documents) stored in private bucket with signed URL access

### 20.4 Storage

- S3 (or compatible object store)
- Public bucket for profile images
- Private bucket with 1-hour signed URLs for KYC, disputes

---

## 21. Account Deletion and Retention

### 21.1 Soft Delete

- User-initiated from profile
- Account status → `soft_deleted`
- Access revoked; user cannot log in
- Data retained for 30 days

### 21.2 Restore Window

- Within 30 days, user may restore via OTP login + support confirmation
- Restoration returns account to previous state

### 21.3 Permanent Deletion

- Scheduled job runs daily
- Accounts past 30-day window have `account_status → permanently_deleted`
- PII anonymized: phone hashed, name redacted, photos deleted
- Financial, booking, audit records retained in anonymized form for legal minimum

---

## 22. Phone Number Change

### 22.1 Flow

1. User initiates in Profile
2. `POST /v1/users/change-phone/initiate` with current and new phone
3. OTP sent to both phones
4. `POST /v1/users/change-phone/confirm` with both OTPs
5. On success, `user.phone` updated, audit log entry created

### 22.2 Constraints

- New phone must not already exist in system
- If it does, user is prompted to merge accounts (out of scope Phase 1 — return error)

---

## 23. Abuse Protection

### 23.1 Rate Limits

See section 6.4.

### 23.2 Cancellation Abuse

See section 12.6.

### 23.3 Booking Abuse

- Max 5 active bookings per user at once
- Max 5 booking attempts per user per hour

### 23.4 Review Manipulation

- Only one review per booking
- Reviews only after `completed` status

---

## 24. Admin System

### 24.1 Admin Capabilities

- View all providers with filters (status, city, rating)
- Suspend/reinstate providers
- View all bookings with filters
- View all disputes, assign status, resolve
- View review challenges queue, resolve
- View flagged accounts (cancellation abuse)
- View audit logs
- Trigger manual refunds via Razorpay dashboard reference
- View KYC failed providers and manually reinstate

### 24.2 Admin Console

- Separate web-only interface (not in mobile app)
- Role-gated: `admin` role required
- All destructive actions log to AdminAuditLog

### 24.3 Admin Provisioning

- Manual DB insert by internal ops
- No self-registration
- MFA required for admin login (Phase 1: OTP + email verification)

---

## 25. Non-Functional Requirements

### 25.1 Performance Targets

| Endpoint Class | Target (p95) |
|----------------|--------------|
| Read APIs | < 500 ms |
| Write APIs | < 800 ms |
| Booking create | < 1200 ms (excluding Razorpay round-trip) |
| Discovery listing | paginated, 20 per page |

### 25.2 Reliability

- Booking state transitions must be transactional
- Payment verification must be idempotent
- Expiry cron must run every 60 seconds
- SlotHold cleanup cron must run every 60 seconds

### 25.3 Backup and DR

- Daily database backups
- 7-day backup retention minimum
- Restore test required before production launch
- RPO: 24 hours
- RTO: 8 hours

### 25.4 Monitoring

- Sentry for errors
- Structured logs with correlation IDs
- Metrics: booking creation rate, payment success rate, SLA expiry rate, compatibility block rate

---

## 26. Analytics Events

Minimum event instrumentation:

```
otp_sent
otp_verified
role_selected
parent_onboarding_completed
provider_onboarding_completed
kyc_started
kyc_passed
kyc_failed
service_created
availability_slot_created
acceptance_preferences_saved
cancellation_policy_saved
provider_profile_viewed
booking_compatibility_checked
compatibility_blocked
booking_slot_held
slot_hold_expired
payment_order_created
payment_captured
payment_failed
booking_created
booking_accepted
booking_rejected
booking_expired
booking_cancelled_by_parent
booking_cancelled_by_provider
booking_cancelled_by_admin
booking_completed
review_created
review_challenged
review_removed_by_admin
dispute_created
refund_initiated
refund_completed
```

These feed: response rate, recent activity, ranking, funnel analytics.

### 26.1 Response Rate Formula

```
response_rate = (accepted + rejected) / actionable_booking_requests
```
Where `actionable_booking_requests` excludes parent-cancelled-before-response bookings.

- Rolling 30 days
- Fallback to lifetime if volume < 5

### 26.2 Recent Activity

`recent_activity_at` = last timestamp where provider performed any of: service update, slot update, booking accept/reject, review response.

---

## 27. Accessibility and i18n

### 27.1 Languages

English, Hindi, Gujarati. All user-facing copy externalized to translation files from day one.

### 27.2 Accessibility

- Minimum 14pt body text
- Tappable targets ≥ 44pt
- No critical action text embedded only in images
- Layout must accommodate longer Hindi and Gujarati translations (no fixed-width clipping)
- Color contrast: WCAG AA minimum

---

## 28. Security

- HTTPS everywhere
- JWT with 30-day expiry, refresh flow
- Aadhaar/govt ID number always masked in logs, storage, and UI (last 4 digits only)
- KYC documents in private bucket with signed URLs
- Razorpay webhook signature verification mandatory
- SQL injection prevention via parameterized queries / ORM
- Rate limiting on all endpoints
- PII encrypted at rest

---

## 29. Definition of Done

Phase 1 is complete only when all of the following are true.

### 29.1 User System

- [ ] OTP login works end-to-end
- [ ] Role selection presented to new users
- [ ] Users can hold and switch between both parent and provider roles
- [ ] Phone number change via dual-OTP works

### 29.2 Pet Parent System

- [ ] Parent onboarding works end-to-end
- [ ] Users can create, edit, archive multiple pets
- [ ] Care profile enforced before booking
- [ ] Booking blocked if no pet

### 29.3 Provider System

- [ ] Provider onboarding complete flow works
- [ ] KYC verification via Signzy integrated
- [ ] KYC retry (3x, 30-min cooldown) works
- [ ] Services with all pricing types creatable
- [ ] Availability slots creatable
- [ ] Acceptance preferences saveable
- [ ] Cancellation policy saveable
- [ ] Auto-activation on meeting all criteria

### 29.4 Marketplace

- [ ] Ahmedabad users see active providers
- [ ] Non-Ahmedabad users see "Coming soon" state
- [ ] Ranking follows priority: verified > rating > response rate > recent activity

### 29.5 Booking System

- [ ] Compatibility check runs per pet
- [ ] Multi-pet booking up to 3 pets works
- [ ] Blocked compatibility prevents booking
- [ ] Review_required compatibility requires parent acknowledgment
- [ ] SlotHold prevents concurrent bookings
- [ ] SlotHold expires after 10 minutes
- [ ] Booking moves to `pending` only after payment verification
- [ ] SLA expiry cron transitions bookings to `expired`
- [ ] Provider can accept, reject, complete
- [ ] Cancellation flows work for parent, provider, admin

### 29.6 Payments

- [ ] Razorpay order creation works
- [ ] Backend signature verification works
- [ ] Webhook handles captured, failed, refund events
- [ ] Refund triggered automatically for rejection, expiry, pre-acceptance cancellation
- [ ] Payment status surfaced to parent

### 29.7 Reviews

- [ ] Reviews creatable only post-completion
- [ ] Rating aggregates update correctly
- [ ] Challenge flow creates admin queue item
- [ ] Admin can remove review with reason logged
- [ ] Removal updates aggregates

### 29.8 Disputes

- [ ] Parent can raise dispute with type selection
- [ ] Admin can progress dispute through states
- [ ] Resolution summary captured on close

### 29.9 Admin

- [ ] Admin console web interface live
- [ ] Provider list with filters
- [ ] Provider suspend/reinstate works with side effects
- [ ] Booking list with filters
- [ ] Dispute queue with state management
- [ ] Review challenge queue with 72h SLA visible
- [ ] Audit log accessible

### 29.10 Notifications

- [ ] SMS triggered for all events in section 19.2
- [ ] Failed handoff retries once, then alerts ops

### 29.11 i18n and Accessibility

- [ ] All UI strings externalized
- [ ] English, Hindi, Gujarati translations loaded
- [ ] Language selectable during onboarding
- [ ] Layouts accommodate all three languages

### 29.12 Non-Functional

- [ ] p95 latency targets met
- [ ] Daily DB backups running
- [ ] Restore test completed before launch
- [ ] Sentry integrated
- [ ] Core analytics events firing

### 29.13 Security

- [ ] HTTPS enforced
- [ ] JWT lifecycle working
- [ ] PII masking in logs and UI verified
- [ ] Razorpay webhook signature verification live
- [ ] Rate limits enforced

---

*End of PRD*
