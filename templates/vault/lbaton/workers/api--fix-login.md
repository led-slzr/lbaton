---
status: active
field: example
repos: api
branch: fix/login
lts_id: api-lts/fix-login
path: ~/work/acme/api-lts/fix-login
session_id: 00000000-0000-0000-0000-000000000000
autonomy: auto
scope: Login fails for email addresses that contain a plus sign
areas: src/auth, src/users/normalize.ts
parent:
created: 2026-01-12 09:30
updated: 2026-01-12 11:05
---

## Brief

**Task.** Users with a `+` in their email ("sam+test@…") cannot log in since last week. Done means
they can, with a test that covers it.

**Context.** Reported in the support channel; two customers so far. The user prefers a small fix
over a refactor of the auth module.

**Leads.**
- Login lowercases and trims the email before lookup in `src/auth/login.ts` (unverified, from a
  quick read).
- Signup may store the address differently, so the lookup misses (unverified, guess).

**Boundaries.** Do not change how existing addresses are stored without asking.

## Findings

- Verified: signup stores the raw address; login URL-decodes it first, turning `+` into a space.
  The brief's second lead was right, the first was not the cause.
- Fix is in `src/users/normalize.ts`; the same helper is used by password reset.

## Inbox

- [x] 2026-01-12 10:40 — Also check the password-reset form, same symptom reported.

## Log

- 2026-01-12 10:10 — Reproduced locally with sam+test@example.test.
- 2026-01-12 11:05 — PR opened, waiting for review.
