# PawMigos — Phase 1 User Stories

**Version:** 1.0
**Companion to:** 01_PRD.md, 02_Architecture.md, 03_Sprint_Plan.md

Each story follows: **As a [role], I want to [action], so that [outcome]** with acceptance criteria and dependency notes.

Stories are grouped by epic and tagged with their target sprint.

---

## Epic Index

1. Authentication and Account
2. Pet Parent Onboarding
3. Pet Management
4. Pet Care Profiles
5. Provider Onboarding
6. Provider KYC
7. Provider Preferences and Policies
8. Services
9. Availability
10. Discovery and Marketplace
11. Compatibility Check
12. Booking Flow
13. Payment
14. Booking Lifecycle (Provider Actions)
15. Booking Lifecycle (Parent Actions)
16. Cancellation
17. Reviews
18. Disputes
19. Notifications
20. Admin — Providers
21. Admin — Bookings and Disputes
22. Admin — Reviews
23. Account Management
24. Localization and Accessibility

---

## Epic 1: Authentication and Account

### US-1.1 — First-time OTP Login [Sprint 1]

**As a** new user
**I want to** log in using my phone number and OTP
**So that** I can access PawMigos without creating a password

**Acceptance Criteria**
- Given I open the app, when I enter my phone number, then I receive an OTP via SMS within 30 seconds
- Given I enter a valid OTP, when I submit, then I am logged in and directed to role selection
- Given I enter an invalid OTP, when I submit, then I see "Invalid code" and can retry up to 3 times
- Given I request OTP 6 times in an hour, when I request again, then I am rate-limited with a clear message

**Dependencies:** MSG91 setup, OTP session storage in Redis

---

### US-1.2 — Role Selection for New User [Sprint 1]

**As a** new user
**I want to** choose whether I'm signing up as a Pet Parent or Service Provider
**So that** I see the right onboarding flow

**Acceptance Criteria**
- Given I'm a new user post-OTP, when I see role selection, then I see two clear options: Pet Parent and Service Provider
- Given I select Pet Parent, when I continue, then I enter parent onboarding
- Given I select Service Provider, when I continue, then I enter provider onboarding
- Given I skip role selection, when I try to use the app, then I'm returned to role selection

---

### US-1.3 — Role Switching [Sprint 4]

**As a** user who holds both roles
**I want to** switch between Pet Parent and Service Provider mode
**So that** I can book services and offer services from one account

**Acceptance Criteria**
- Given I have both roles, when I open Profile, then I see a role switcher
- Given I switch roles, when the switch completes, then the app shows the dashboard for that role
- Given I switch to a role I haven't onboarded for, when the switch completes, then I'm taken to that role's onboarding

---

### US-1.4 — Session Persistence [Sprint 1]

**As a** returning user
**I want to** stay logged in across app restarts
**So that** I don't have to re-authenticate every time

**Acceptance Criteria**
- Given I logged in yesterday, when I open the app today, then I see my home screen without re-login
- Given my token is expiring soon, when I open the app, then the token refreshes silently
- Given my refresh token has expired, when I open the app, then I see the login screen

---

### US-1.5 — Logout [Sprint 1]

**As a** logged-in user
**I want to** log out from Profile
**So that** I can secure my account on a shared device

**Acceptance Criteria**
- Given I'm logged in, when I tap Logout in Profile, then I see a confirmation dialog
- Given I confirm logout, when the action completes, then my tokens are revoked and I see the login screen

---

## Epic 2: Pet Parent Onboarding

### US-2.1 — Complete Parent Profile [Sprint 2]

**As a** new pet parent
**I want to** provide my name, city, and preferred language
**So that** the app can personalize my experience

**Acceptance Criteria**
- Given I'm on parent onboarding, when I enter name and select city, then I can proceed
- Given I'm in Ahmedabad, when I complete onboarding, then I see the full marketplace
- Given I'm in any other city, when I complete onboarding, then I see "Coming to your city soon"
- Given I select Hindi or Gujarati as preferred language, when onboarding completes, then the app UI is in that language

---

### US-2.2 — Optional Profile Photo [Sprint 2]

**As a** pet parent
**I want to** optionally add a profile photo
**So that** providers can see who they're dealing with

**Acceptance Criteria**
- Given I'm on the profile step, when I skip photo upload, then I can still proceed
- Given I upload a photo, when I continue, then the photo is stored and displayed on my profile
- Given I upload a file > 5MB, when I attempt upload, then I see "File too large" and can retry

---

### US-2.3 — Declare Pet Intent [Sprint 2]

**As a** new pet parent
**I want to** indicate whether I currently have a pet
**So that** I'm not forced to create a fake pet to browse

**Acceptance Criteria**
- Given I'm on the pet intent step, when I select "Yes, I have a pet", then I go to pet creation
- Given I select "Not yet", when I continue, then I reach the home screen in browse-only mode
- Given I'm in browse-only mode, when I attempt to book, then I'm prompted to add a pet first

---

## Epic 3: Pet Management

### US-3.1 — Add a Pet [Sprint 2]

**As a** pet parent
**I want to** add my pet's identity and physical details
**So that** providers know what kind of pet I have

**Acceptance Criteria**
- Given I tap "Add Pet", when the form loads, then I see fields: name, type, breed, age group, sex, weight range, neuter status
- Given I fill required fields, when I save, then my pet is created and appears in my pet list
- Given I leave a required field blank, when I tap save, then I see clear field-level errors
- Given I upload a pet photo, when I save, then the photo is associated with the pet

---

### US-3.2 — View Pet List [Sprint 2]

**As a** pet parent with multiple pets
**I want to** see a list of all my pets
**So that** I can manage them and choose one for booking

**Acceptance Criteria**
- Given I have pets, when I open the Pets tab, then I see each pet with name, photo, type
- Given a pet is archived, when I open the Pets tab, then I don't see it by default
- Given I tap a pet, when the detail loads, then I see all their info and care profile state

---

### US-3.3 — Edit Pet Details [Sprint 2]

**As a** pet parent
**I want to** update my pet's details
**So that** information stays current

**Acceptance Criteria**
- Given I tap Edit on a pet, when I modify fields and save, then changes persist
- Given the pet has an active booking, when I edit non-critical fields, then I can save
- Given the pet has an active booking, when I try to archive, then I see "Cannot archive pet with active booking"

---

### US-3.4 — Archive a Pet [Sprint 2]

**As a** pet parent
**I want to** archive pets I no longer own
**So that** they don't clutter my list or appear in booking selection

**Acceptance Criteria**
- Given I tap archive, when I confirm, then the pet becomes inactive
- Given a pet is archived, when I try to book, then they don't appear in pet selection
- Given a pet has an active booking, when I try to archive, then I am blocked

---

## Epic 4: Pet Care Profiles

### US-4.1 — Complete Care Profile [Sprint 3]

**As a** pet parent
**I want to** fill out my pet's health, behavior, and feeding details
**So that** providers can care for my pet safely

**Acceptance Criteria**
- Given I open care profile, when the form loads, then I see sections: Health, Behavior, Feeding, Emergency Contact
- Given I fill all required fields, when I save, then `care_profile_completed` becomes true
- Given I skip the care profile, when I try to book a service requiring it, then I'm forced to complete it first

---

### US-4.2 — Update Care Profile [Sprint 3]

**As a** pet parent
**I want to** update my pet's care info as it changes
**So that** providers always have current details

**Acceptance Criteria**
- Given I open an existing profile, when I edit and save, then changes persist
- Given my pet has an accepted booking, when I update the profile, then changes are visible to the provider
- Given I change vaccination status to "not up to date", when the booking is not yet accepted, then compatibility re-check may change the result

---

### US-4.3 — Booking Gate on Care Profile [Sprint 3]

**As a** pet parent
**I want** the app to remind me to complete the care profile before booking
**So that** I don't get stuck at booking time

**Acceptance Criteria**
- Given my pet has no care profile, when I select that pet in booking, then I see "Complete care profile to continue"
- Given I tap the prompt, when the form opens, then I complete it and return to booking
- Given the service doesn't require care profile, when I select the pet, then I can continue without it

---

## Epic 5: Provider Onboarding

### US-5.1 — Start Provider Onboarding [Sprint 4]

**As a** user who wants to offer services
**I want to** start provider onboarding
**So that** I can begin listing my services

**Acceptance Criteria**
- Given I select Service Provider role, when I start onboarding, then I see the steps clearly labeled
- Given I'm already a parent, when I start provider onboarding, then my existing account is preserved and the provider role is added

---

### US-5.2 — Provider Profile Basics [Sprint 4]

**As a** provider
**I want to** set my display name, business name, bio, and city
**So that** pet parents can identify my business

**Acceptance Criteria**
- Given I fill display name and city, when I continue, then my provider profile is created as `draft`
- Given I leave business name blank, when I continue, then I can still proceed
- Given I upload a profile photo, when I save, then it's visible on my provider card later

---

### US-5.3 — Provider Dashboard Access [Sprint 4]

**As a** draft-status provider
**I want to** see what I still need to do to go live
**So that** I can complete my setup

**Acceptance Criteria**
- Given I'm in draft, when I open the provider dashboard, then I see a checklist of required steps
- Given I complete a step, when I return, then that step is marked done
- Given all steps are done, when I return, then my profile activates automatically

---

## Epic 6: Provider KYC

### US-6.1 — Start KYC Verification [Sprint 5]

**As a** provider
**I want to** verify my identity via Aadhaar
**So that** pet parents can trust me

**Acceptance Criteria**
- Given I start KYC, when Signzy opens, then I complete Aadhaar OTP + selfie
- Given verification succeeds, when I return to the app, then my status is `verified`
- Given verification fails, when I return, then I see a retry option with clear reason

---

### US-6.2 — Retry Failed KYC [Sprint 5]

**As a** provider whose KYC failed
**I want to** retry verification
**So that** I can still become active

**Acceptance Criteria**
- Given my KYC failed, when I retry, then I can attempt up to 3 times total
- Given I've failed within the last 30 minutes, when I try again, then I see "Please wait before retrying"
- Given I've failed 3 times, when I try again, then I see "Please contact support" and my account goes to manual review

---

### US-6.3 — KYC Data Privacy [Sprint 5]

**As a** provider
**I want** my Aadhaar number protected
**So that** my sensitive data isn't exposed

**Acceptance Criteria**
- Given my KYC is verified, when I view my profile, then I see only the last 4 digits of my Aadhaar
- Given an admin views my record, when they look at my profile, then they see only the masked reference
- Given logs are written, when they include my record, then the Aadhaar is redacted

---

## Epic 7: Provider Preferences and Policies

### US-7.1 — Set Acceptance Preferences [Sprint 5]

**As a** provider
**I want to** specify which pets I accept
**So that** I don't get booking requests I can't fulfill

**Acceptance Criteria**
- Given I open acceptance preferences, when the form loads, then I see fields for pet types, max size, vaccination requirement, breed restrictions, senior pet policy, medication, aggression, escape risk, multi-pet support
- Given I save preferences, when a parent attempts a booking, then the compatibility engine uses these rules
- Given I restrict a breed, when a parent with that breed tries to book, then they're blocked with reason

---

### US-7.2 — Set Cancellation Policy [Sprint 5]

**As a** provider
**I want to** define my cancellation terms
**So that** parents know what to expect

**Acceptance Criteria**
- Given I open cancellation policy, when the form loads, then I see fields for free cancellation hours, late note, no-show note
- Given I save, when I preview, then the policy_display_text is shown as parents will see it
- Given I edit my policy later, when a parent has an existing booking, then their booking uses the snapshot from when they booked

---

### US-7.3 — Multi-Pet Booking Toggle [Sprint 5]

**As a** provider
**I want to** choose whether I accept multi-pet bookings
**So that** I control my capacity

**Acceptance Criteria**
- Given I enable multi-pet support, when I set max pets per booking (up to 3), then the compatibility engine allows bookings up to that count
- Given I disable multi-pet, when a parent selects 2+ pets, then they see "This provider accepts one pet per booking"

---

## Epic 8: Services

### US-8.1 — Create a Service [Sprint 6]

**As a** provider
**I want to** create a bookable service
**So that** parents can book me

**Acceptance Criteria**
- Given I tap Add Service, when the form loads, then I see fields: category, title, description, pricing type, base price, per-pet surcharge (if applicable), duration
- Given I select "flat_plus_per_pet", when I save without surcharge value, then I see "Per-pet surcharge required for this pricing type"
- Given I create a service, when I return to my services list, then I see it
- Given the service supports multi-pet and matches my acceptance prefs, when parents browse, then they see multi-pet as an option

---

### US-8.2 — Edit a Service [Sprint 6]

**As a** provider
**I want to** update service details
**So that** my offerings stay current

**Acceptance Criteria**
- Given I edit a service, when I save, then changes apply to new bookings
- Given I edit price, when existing bookings exist, then those bookings use the original priced snapshot
- Given I delete a service with active bookings, when I confirm, then I see "Cannot delete service with active bookings"

---

### US-8.3 — Pricing Preview [Sprint 6]

**As a** provider
**I want to** see a pricing preview as I configure
**So that** I understand what parents will pay

**Acceptance Criteria**
- Given I set pricing type and values, when I view the preview, then I see example calculations for 1 and 3 pets
- Given I use hourly pricing, when I view preview, then I see pricing for 1, 2, 3 hour bookings

---

## Epic 9: Availability

### US-9.1 — Create an Availability Slot [Sprint 6]

**As a** provider
**I want to** define weekly slots when I'm available
**So that** parents know when they can book

**Acceptance Criteria**
- Given I tap Add Slot, when the form loads, then I see day of week, start time, end time, capacity
- Given I create overlapping slots for the same service, when I save, then I see "Slots cannot overlap"
- Given I set capacity > 1 for a non-group service, when I save, then I see a warning

---

### US-9.2 — Edit and Delete Slots [Sprint 6]

**As a** provider
**I want to** modify my availability
**So that** my schedule reflects reality

**Acceptance Criteria**
- Given I edit a slot with no bookings, when I save, then changes apply
- Given I delete a slot with upcoming bookings, when I confirm, then I see "Cannot delete slot with active bookings"
- Given I deactivate a slot, when parents browse future dates, then the slot no longer shows as bookable

---

## Epic 10: Discovery and Marketplace

### US-10.1 — Browse Providers by Category [Sprint 7]

**As a** pet parent
**I want to** browse providers by service category
**So that** I can find the type of service I need

**Acceptance Criteria**
- Given I open the marketplace, when I tap Grooming, then I see Ahmedabad grooming providers
- Given I'm outside Ahmedabad, when I open the marketplace, then I see "Coming to your city soon"
- Given I scroll to the end of a list, when more providers exist, then I see pagination loading

---

### US-10.2 — View Provider Detail [Sprint 7]

**As a** pet parent
**I want to** see a provider's full profile before booking
**So that** I can make an informed choice

**Acceptance Criteria**
- Given I tap a provider card, when the detail loads, then I see photo, name, bio, services, reviews, cancellation policy, verified badge
- Given the provider has no reviews yet, when I view reviews, then I see "No reviews yet"
- Given I want to book, when I tap Book, then I enter the booking flow

---

### US-10.3 — Ranking Visible to Parents [Sprint 7]

**As a** pet parent
**I want** higher-quality providers to appear first
**So that** I find trusted options quickly

**Acceptance Criteria**
- Given multiple providers match filters, when the list renders, then verified providers appear before unverified
- Given two verified providers differ in rating, when the list renders, then higher-rated appears first
- Given ratings are equal, when the list renders, then higher response rate appears first

---

## Epic 11: Compatibility Check

### US-11.1 — Pre-Booking Compatibility Check [Sprint 8]

**As a** pet parent
**I want** the app to check if my pet(s) are a fit for this provider
**So that** I don't waste time on a booking that won't work

**Acceptance Criteria**
- Given I select pets in the booking flow, when compatibility runs, then I see per-pet results
- Given any pet is blocked, when I view results, then I see the specific reason and cannot proceed
- Given any pet requires review, when I view results, then I see the reason and an acknowledgment checkbox
- Given all pets are compatible, when I view results, then I see a green check and can proceed

---

### US-11.2 — Clear Block Reasons [Sprint 8]

**As a** pet parent blocked from booking
**I want to** understand why
**So that** I can take action or find another provider

**Acceptance Criteria**
- Given my pet is blocked for vaccination, when I view the reason, then I see "Provider requires up-to-date vaccination"
- Given my pet's breed is restricted, when I view, then I see "Provider does not accept this breed"
- Given multiple reasons apply, when I view, then I see all of them

---

### US-11.3 — Review Required Acknowledgment [Sprint 8]

**As a** pet parent
**I want to** acknowledge that my pet needs provider review
**So that** I understand the provider may decline

**Acceptance Criteria**
- Given my pet triggers review_required, when I view, then I see "Provider will review your booking before accepting"
- Given I must check the acknowledgment box, when I don't, then the Continue button is disabled

---

## Epic 12: Booking Flow

### US-12.1 — Select Pets for Booking [Sprint 9]

**As a** pet parent
**I want to** pick which pets to book for
**So that** I can book for one or multiple pets at once

**Acceptance Criteria**
- Given the service and provider support multi-pet, when I see pet selection, then I can pick 1-3 pets
- Given the service doesn't support multi-pet, when I see pet selection, then I can only pick 1
- Given I pick an archived pet, when I view the list, then it doesn't appear

---

### US-12.2 — Select Date and Slot [Sprint 9]

**As a** pet parent
**I want to** pick a date and time
**So that** I can book when it suits me

**Acceptance Criteria**
- Given I pick a date, when slots load, then I see only slots available that day
- Given a slot is at capacity, when I view slots, then that slot is greyed out
- Given I pick a slot, when I continue, then the slot is held for 10 minutes

---

### US-12.3 — Slot Hold Countdown [Sprint 9]

**As a** pet parent
**I want to** see how much time I have to pay
**So that** I don't lose my slot

**Acceptance Criteria**
- Given my slot is held, when I view the payment screen, then I see a 10-minute countdown
- Given the timer hits zero, when I try to pay, then I see "Your hold expired, please start again"
- Given I complete payment before timer ends, when verification succeeds, then my booking is created

---

### US-12.4 — Duplicate Booking Prevention [Sprint 9]

**As a** pet parent
**I want** accidental duplicate bookings prevented
**So that** I'm not charged twice

**Acceptance Criteria**
- Given I double-tap "Book Now", when both requests hit the server, then only one booking is created
- Given I retry after a network error, when the retry succeeds, then the system recognizes the idempotency key and returns the existing booking

---

## Epic 13: Payment

### US-13.1 — Pay for Booking [Sprint 10]

**As a** pet parent
**I want to** pay via Razorpay
**So that** my booking is confirmed

**Acceptance Criteria**
- Given my slot is held, when I tap Pay, then Razorpay checkout opens with the correct amount
- Given I complete payment, when the app verifies, then my booking moves to pending
- Given payment fails, when I return, then I see "Payment failed, please try again" with retry option

---

### US-13.2 — See Price Breakdown [Sprint 10]

**As a** pet parent
**I want to** see what I'm paying for
**So that** I trust the charge

**Acceptance Criteria**
- Given I'm on payment confirmation, when I view the breakdown, then I see base price, per-pet surcharge (if any), platform fee, total
- Given multiple pets, when I view, then I see exactly how the surcharge was calculated

---

### US-13.3 — Automatic Refund on Rejection [Sprint 10]

**As a** pet parent whose booking was rejected
**I want to** get my money back automatically
**So that** I'm not chasing refunds

**Acceptance Criteria**
- Given my booking is rejected, when the rejection is processed, then a refund is initiated within minutes
- Given the refund is processing, when I view the booking, then I see "Refund in progress"
- Given the refund completes, when I view the booking, then I see "Refunded" with the amount

---

### US-13.4 — Payment Webhook Reconciliation [Sprint 10]

**As a** system
**I need** to handle cases where the mobile app misses the payment verification call
**So that** no paid bookings are lost

**Acceptance Criteria**
- Given the webhook arrives before client verify, when processed, then the booking is created from the SlotHold
- Given the webhook arrives after client verify, when processed, then it's recognized as already-handled and no duplicate action occurs

---

## Epic 14: Booking Lifecycle (Provider Actions)

### US-14.1 — See Incoming Booking Requests [Sprint 11]

**As a** provider
**I want to** see new booking requests with an SLA countdown
**So that** I can respond in time

**Acceptance Criteria**
- Given a new booking arrives, when I check my dashboard, then I see it at the top with time remaining
- Given SLA time is < 5 minutes, when I view, then the countdown is highlighted in red
- Given the SLA expires, when I view, then the booking shows "Expired"

---

### US-14.2 — Accept a Booking [Sprint 11]

**As a** provider
**I want to** accept a booking
**So that** the pet parent is confirmed

**Acceptance Criteria**
- Given I tap Accept, when I confirm, then the booking moves to accepted
- Given I accept after the SLA, when I try, then I see "Booking has expired"
- Given I accept, when the parent receives SMS, then they see confirmation

---

### US-14.3 — Reject a Booking [Sprint 11]

**As a** provider
**I want to** reject a booking I can't fulfill
**So that** the pet parent can book elsewhere

**Acceptance Criteria**
- Given I tap Reject, when I confirm, then the booking moves to rejected and refund is initiated
- Given I reject, when the parent checks, then they see the rejection reason (if provided)

---

### US-14.4 — Mark Booking Complete [Sprint 11]

**As a** provider
**I want to** mark a service as completed
**So that** the pet parent can leave a review and payout is tracked

**Acceptance Criteria**
- Given the booking date has passed, when I tap Complete, then the booking moves to completed
- Given the booking date hasn't yet passed, when I try to complete, then I see "Cannot complete before service date"
- Given I mark complete, when the parent checks, then they see they can leave a review

---

### US-14.5 — Provider Cancellation Side Effects [Sprint 11]

**As a** provider who must cancel
**I want** the parent to be refunded and notified
**So that** they're not left stuck

**Acceptance Criteria**
- Given I cancel an accepted booking, when I confirm, then the parent gets SMS notification
- Given I cancel, when the refund runs, then the parent is fully refunded
- Given I cancel 2+ times in 30 days, when the threshold is hit, then my account is flagged for admin review

---

## Epic 15: Booking Lifecycle (Parent Actions)

### US-15.1 — View My Bookings [Sprint 11]

**As a** pet parent
**I want to** see all my past and upcoming bookings
**So that** I can track my activity

**Acceptance Criteria**
- Given I open the Bookings tab, when the list loads, then I see upcoming, past, and cancelled sections
- Given I tap a booking, when the detail loads, then I see provider info, pets, price, status, policy, actions

---

### US-15.2 — Cancel a Pending Booking [Sprint 11]

**As a** pet parent
**I want to** cancel a booking that hasn't been accepted
**So that** I get a full refund

**Acceptance Criteria**
- Given my booking is pending, when I cancel, then the refund is initiated automatically
- Given I cancel, when the provider checks, then they see the cancellation

---

### US-15.3 — Cancel an Accepted Booking [Sprint 11]

**As a** pet parent
**I want to** cancel an accepted booking
**So that** I can reclaim what's refundable per policy

**Acceptance Criteria**
- Given I initiate cancellation, when the confirmation shows, then I see the cancellation policy snapshot
- Given I confirm, when the refund logic runs, then policy is evaluated and refund (if any) is initiated
- Given the policy's free-cancellation window has passed, when I cancel, then I see "Refund not guaranteed" and admin review may be required

---

## Epic 16: Cancellation

### US-16.1 — See Policy Before Booking [Sprint 5 / 12]

**As a** pet parent
**I want to** see the provider's cancellation policy before I pay
**So that** I know my risk

**Acceptance Criteria**
- Given I'm on the payment confirmation screen, when I view it, then the policy is visible
- Given I'm on the booking detail, when I view it, then the policy (snapshot) is visible

---

### US-16.2 — Abuse Flagging [Sprint 11]

**As an** admin
**I want** users and providers flagged when they cancel too often
**So that** I can review abuse

**Acceptance Criteria**
- Given a parent cancels 3 bookings in 30 days, when the threshold hits, then their account is flagged
- Given a provider cancels 2 bookings in 30 days, when the threshold hits, then they're flagged and ranking is reduced

---

## Epic 17: Reviews

### US-17.1 — Leave a Review [Sprint 12]

**As a** pet parent with a completed booking
**I want to** leave a rating and comment
**So that** other pet parents benefit from my experience

**Acceptance Criteria**
- Given my booking is completed, when I open the booking, then I see "Leave a review"
- Given I submit rating and text, when the review is saved, then it appears on the provider's profile
- Given I've already reviewed this booking, when I try again, then I'm blocked

---

### US-17.2 — Provider Challenge Review [Sprint 12]

**As a** provider who disputes a review
**I want to** challenge it
**So that** an admin can assess

**Acceptance Criteria**
- Given I view a review, when I tap Challenge, then I enter a reason
- Given I submit, when the challenge is processed, then an admin queue item is created with 72h SLA
- Given the admin decides, when I check, then I'm notified of the outcome
- Given my challenge is pending, when the review is displayed, then it still appears (challenge doesn't auto-hide)

---

### US-17.3 — Rating Aggregation [Sprint 12]

**As a** provider
**I want** my rating to update when reviews are added or removed
**So that** my score reflects reality

**Acceptance Criteria**
- Given a new review is created, when the aggregate runs, then my rating_average and rating_count update
- Given an admin removes a review, when the aggregate runs, then my rating excludes that review
- Given a review is challenged but not removed, when the aggregate runs, then nothing changes

---

## Epic 18: Disputes

### US-18.1 — Raise a Dispute [Sprint 12]

**As a** pet parent with an issue
**I want to** raise a formal dispute
**So that** admin can help resolve it

**Acceptance Criteria**
- Given I open a booking, when I tap Raise Issue, then I see dispute type options: payment, service quality, provider cancellation, pet safety
- Given I submit with description, when the dispute is created, then it enters the admin queue
- Given my dispute is `pet_safety_incident`, when created, then admin is alerted high-priority

---

### US-18.2 — Track Dispute Status [Sprint 12]

**As a** pet parent with an open dispute
**I want to** see progress
**So that** I know when resolution is coming

**Acceptance Criteria**
- Given my dispute is open, when I view the booking, then I see status: open, under_review, resolved, closed
- Given admin closes the dispute, when I view, then I see the resolution summary

---

## Epic 19: Notifications

### US-19.1 — Receive Booking SMS Updates [Sprint 12]

**As a** pet parent
**I want to** receive SMS for key booking events
**So that** I know what's happening without opening the app

**Acceptance Criteria**
- Given my booking is accepted, when the acceptance is processed, then I receive an SMS
- Given my booking is rejected, expired, or cancelled, when it happens, then I receive an SMS
- Given my refund is processed, when it completes, then I receive an SMS
- Given an SMS fails to send, when retry also fails, then ops is alerted and the booking does not proceed to pending

---

### US-19.2 — Provider SMS on New Request [Sprint 12]

**As a** provider
**I want** an immediate SMS when a new booking arrives
**So that** I can respond within SLA

**Acceptance Criteria**
- Given a new booking is created, when I'm online or offline, then I receive an SMS
- Given I don't respond, when 30 min pass, then the booking expires and I receive an SMS about that too

---

## Epic 20: Admin — Providers

### US-20.1 — View and Filter Providers [Sprint 13]

**As an** admin
**I want to** see all providers with filters
**So that** I can manage them

**Acceptance Criteria**
- Given I open the providers page, when the list loads, then I see all providers with status, city, rating
- Given I filter by suspended status, when applied, then I see only suspended providers
- Given I search by name or phone, when applied, then I see matches

---

### US-20.2 — Suspend a Provider [Sprint 13]

**As an** admin
**I want to** suspend a provider for policy violations
**So that** users are protected

**Acceptance Criteria**
- Given I suspend a provider, when I confirm, then their status is suspended and they are hidden from discovery
- Given future bookings exist, when suspension runs, then those bookings are cancelled and refunded
- Given I suspend, when complete, then an audit log entry is created

---

### US-20.3 — Reinstate a Provider [Sprint 13]

**As an** admin
**I want to** reinstate a suspended provider
**So that** they can continue operating after resolution

**Acceptance Criteria**
- Given a provider was suspended, when I reinstate, then their status returns to active (if activation criteria still hold)
- Given I reinstate, when complete, then an audit entry is created

---

### US-20.4 — Handle KYC Manual Review [Sprint 13]

**As an** admin
**I want to** review providers who failed KYC 3 times
**So that** legitimate providers can still onboard

**Acceptance Criteria**
- Given a provider is in `kyc_failed_manual_review`, when I open their record, then I see their KYC attempts and any notes
- Given I approve manually, when confirmed, then they can retry or are marked verified
- Given I reject, when confirmed, then their provider account is deactivated

---

## Epic 21: Admin — Bookings and Disputes

### US-21.1 — View All Bookings [Sprint 13]

**As an** admin
**I want to** see all bookings with filters
**So that** I can investigate issues

**Acceptance Criteria**
- Given I open the bookings page, when the list loads, then I see recent bookings with status, parties, amount
- Given I filter by status or date range, when applied, then I see matching bookings
- Given I open a booking detail, when it loads, then I see the full state including compatibility snapshot and policy snapshot

---

### US-21.2 — Manage Dispute Queue [Sprint 13]

**As an** admin
**I want to** progress disputes through states
**So that** they get resolved

**Acceptance Criteria**
- Given I open the dispute queue, when it loads, then I see open disputes with priority indicators
- Given I update a dispute, when I save status + notes, then the change is logged
- Given I close a dispute, when I enter resolution, then the parent is notified

---

### US-21.3 — Cancel a Booking as Admin [Sprint 13]

**As an** admin
**I want to** cancel a booking in exceptional cases
**So that** I can resolve disputes

**Acceptance Criteria**
- Given I open a booking, when I tap Admin Cancel, then I see a reason form
- Given I confirm, when the cancellation runs, then appropriate parties are notified and refund is triggered per admin decision

---

## Epic 22: Admin — Reviews

### US-22.1 — Review Challenge Queue [Sprint 13]

**As an** admin
**I want to** see all challenged reviews with SLA
**So that** I don't miss the 72h window

**Acceptance Criteria**
- Given I open the queue, when it loads, then I see challenged reviews ordered by SLA urgency
- Given SLA is < 6 hours away, when I view, then the row is highlighted

---

### US-22.2 — Remove a Review [Sprint 13]

**As an** admin
**I want to** remove a review that violates policy
**So that** providers are treated fairly

**Acceptance Criteria**
- Given I view a challenged review, when I tap Remove, then I enter a reason
- Given I confirm, when removal completes, then the provider's aggregate rating recalculates and the provider is notified
- Given I keep the review, when I confirm, then the challenge is closed and the provider is notified

---

## Epic 23: Account Management

### US-23.1 — Change Phone Number [Sprint 14 / can be deferred to post-launch]

**As a** user
**I want to** change my phone number
**So that** I can maintain my account if my number changes

**Acceptance Criteria**
- Given I open Change Phone, when I enter new phone, then OTPs are sent to both old and new
- Given I submit both OTPs, when both verify, then my phone is updated
- Given the new phone already has an account, when I try, then I see "This phone is already registered"

---

### US-23.2 — Delete My Account [Sprint 14]

**As a** user
**I want to** delete my account
**So that** my data is removed if I choose to leave

**Acceptance Criteria**
- Given I tap Delete Account, when I confirm, then my account is soft-deleted and I'm logged out
- Given within 30 days I log in, when OTP verifies, then I can restore my account
- Given 30 days pass, when the purge worker runs, then my PII is anonymized

---

### US-23.3 — Change Preferred Language [Sprint 14]

**As a** user
**I want to** switch between English, Hindi, and Gujarati
**So that** I use the app in my preferred language

**Acceptance Criteria**
- Given I change preferred language in Profile, when I save, then UI updates immediately
- Given a new language is selected, when I get an SMS, then it arrives in that language (if template available)

---

## Epic 24: Localization and Accessibility

### US-24.1 — Hindi Language Support [Sprint 14]

**As a** Hindi-speaking user
**I want** the full app in Hindi
**So that** I can use it comfortably

**Acceptance Criteria**
- Given I select Hindi, when I browse, then all screens, buttons, and errors are in Hindi
- Given a label doesn't fit in Hindi, when the screen renders, then the layout accommodates without clipping

---

### US-24.2 — Gujarati Language Support [Sprint 14]

**As a** Gujarati-speaking user in Ahmedabad
**I want** the app in Gujarati
**So that** I can use it in my native language

**Acceptance Criteria**
- Given I select Gujarati, when I browse, then all screens, buttons, and errors are in Gujarati
- Given I switch between languages, when I navigate, then content updates without app restart

---

### US-24.3 — Accessibility Baseline [Sprint 14]

**As a** user with visual or motor impairments
**I want** the app to meet baseline accessibility
**So that** I can use it

**Acceptance Criteria**
- Given I view any screen, when I measure tap targets, then all are ≥ 44pt
- Given I view any screen, when I measure contrast, then it meets WCAG AA minimum
- Given critical actions are shown, when I view them, then text is not embedded only in images

---

## Story Count Summary

| Epic | Stories |
|------|---------|
| 1. Auth and Account | 5 |
| 2. Parent Onboarding | 3 |
| 3. Pet Management | 4 |
| 4. Pet Care Profiles | 3 |
| 5. Provider Onboarding | 3 |
| 6. Provider KYC | 3 |
| 7. Provider Preferences and Policies | 3 |
| 8. Services | 3 |
| 9. Availability | 2 |
| 10. Discovery and Marketplace | 3 |
| 11. Compatibility Check | 3 |
| 12. Booking Flow | 4 |
| 13. Payment | 4 |
| 14. Booking Lifecycle (Provider) | 5 |
| 15. Booking Lifecycle (Parent) | 3 |
| 16. Cancellation | 2 |
| 17. Reviews | 3 |
| 18. Disputes | 2 |
| 19. Notifications | 2 |
| 20. Admin — Providers | 4 |
| 21. Admin — Bookings and Disputes | 3 |
| 22. Admin — Reviews | 2 |
| 23. Account Management | 3 |
| 24. Localization and Accessibility | 3 |
| **Total** | **77** |

---

*End of User Stories Document*
