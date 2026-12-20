# Golden Match API guide

What the app sends and expects. The calls are written in `lib/core/network/api_repositories.dart` and
`lib/features/auth/data/api_auth_repository.dart`. Run the app against a server with:

    flutter run --dart-define=API_BASE_URL=https://api.example.com/v1

## Rules for every endpoint

- JSON over HTTPS, UTF-8. Dates are ISO-8601 (UTC); `birth_date` is `YYYY-MM-DD`.
- Signed-in calls send `Authorization: Bearer <access_token>`.
- Success is any 2xx. An empty body is allowed where no response is listed.
- Errors use the matching 4xx/5xx status and `{"error": {"code": "snake_case", "message": "Shown to the member"}}`.
- The app gives up after 20 seconds.
- Validate everything again on the server. App-side checks are only for convenience.

Codes the app reacts to: `unverified` (login before OTP), `unauthorized` or HTTP 401, `profile_missing` or HTTP 404
on `GET /me/profile`, `invite_limit` (shows the membership offer). Other codes only show `message`; suggested:
`account_exists`, `invalid_credentials`, `invalid_otp`.

## Objects

### User
`id` string, `email` string|null, `phone` string|null (`+` and digits), `created_at` datetime.

### Session
`access_token` string, `refresh_token` string, `user` User.

### Profile
| Field | Type | Notes |
|---|---|---|
| id | string | |
| gender | `male` `female` `lgbtq` | cannot change after creation |
| name | string | 2-30 letters |
| age | int | server computes from `birth_date`; 18+ |
| birth_date | date | omit or null for other members |
| city | string | |
| latitude, longitude | number\|null | omit or coarsen for other members |
| profession, education, marital_status | string | may be empty |
| height_cm | int | |
| about | string | 10-150 characters |
| interests, looking_for | string[] | `looking_for` needs at least one |
| photos | string[] | HTTPS URLs, 3-6; first is the main photo |
| traits | object of string[] | keys as sent by the app |
| verification_status | `none` `pending` `verified` | read-only |
| is_online | bool | read-only |
| telegram_username | string\|null | only return to the owner |

### Invitation
`id`, `from_user_id`, `to_user_id`, `status` (`pending` `accepted` `declined`), `sent_at`, `note` (max 160),
`profile` (the **other** member's Profile, required). A pending invitation expires 48 hours after `sent_at`.

### Match
`id`, `profile` (other member), `matched_at`, `last_message` Message|null, `unread_count` int,
`contact_requests` object: key `whatsapp` or `telegram`, value `null` until the other member agrees, then the handle.

### Message
`id`, `match_id`, `sender_id`, `sent_at`, `type` (`text` `image`), `text` (max 1000), `media_url` string|null,
`status` (`sent` `delivered` `read`).

### Plan
`id`, `title`, `price_cents` int, `currency` (ISO-4217), `interval_months` int, `benefits` string[], `is_popular` bool.

### Membership
`plan_id`, `renews_at`. Return `{"plan_id": null}` or an empty body when there is none.

### Notification
`id`, `type` (`invite` `accepted` `viewed` `membership` `safety`), `title`, `body`, `created_at`, `is_read` bool.

### Settings
`hide_profile`, `show_online`, `push_invitations`, `push_messages`, `email_updates` bool;
`who_can_invite`: `Everyone` `Verified members` `Members with a plan` `Nobody`.

### SupportMessage
`id`, `from_member` bool, `text`, `sent_at`.

## Endpoints

### Auth
`identifier` is a lower-case email or a phone number. Passwords: 8-64 characters with upper case, lower case and a digit.

| Method and path | Request | Response |
|---|---|---|
| POST /auth/register | `identifier`, `password` | none; sends a 6-digit code |
| POST /auth/otp/verify | `identifier`, `code` | Session |
| POST /auth/otp/resend | `identifier`, `purpose`: `register` or `reset_password` | none |
| POST /auth/login | `identifier`, `password` | Session |
| POST /auth/password/forgot | `identifier` | none (same answer whether or not the account exists) |
| POST /auth/password/reset | `identifier`, `code`, `new_password` | none |
| GET /auth/me | | User |
| POST /auth/logout | `refresh_token` | none |
| POST /auth/refresh | `refresh_token` | Session. **Not called by the app yet** |
| POST /auth/web-code | | `code` |
| DELETE /me | | none; erases the account and its data |

Rate-limit login, code checks and code sending.

### Profile and discovery
| Method and path | Request | Response |
|---|---|---|
| GET /me/profile | | Profile, or 404 `profile_missing` |
| PUT /me/profile | Profile (ignore read-only fields) | Profile |
| POST /me/photos | multipart, field `file` (JPEG) | `url` |
| POST /me/verification | multipart, field `file` | Profile with `verification_status: pending` |
| GET /profiles/:id | | Profile |
| GET /discover | query: `min_age`, `max_age`, `city`, `education`, `profession`, `verified_only`, `q` (all optional) | Profile[] |

`/discover` must apply the visibility rules on the server: hide blocked and hidden members; women see only men
whose invitation to them is pending (not expired) or accepted.

### Invitations, matches, chat
| Method and path | Request | Response |
|---|---|---|
| GET /invitations | | Invitation[] sent and received |
| POST /invitations | `to_user_id`, `note` | none; 403 `invite_limit` after 8 for men without a plan |
| POST /invitations/:id/accept | | none; creates the Match |
| POST /invitations/:id/decline | | none |
| DELETE /invitations/:id | | none (withdraw) |
| GET /matches | | Match[] |
| GET /matches/:id/messages | | Message[] oldest first |
| POST /matches/:id/messages | `client_id`, `type`, `text`, `media_url` | Message. Treat `client_id` as an idempotency key |
| POST /matches/:id/read | | none |
| POST /matches/:id/contact-requests | `channel` | none |
| POST /media | multipart, field `file` | `url` |

Men send invitations, women receive them, LGBTQ+ members do both. Enforce this on the server.

### Membership
| Method and path | Request | Response |
|---|---|---|
| GET /plans | | Plan[] |
| GET /me/membership | | Membership |
| POST /checkout | `plan_id`, `method` | `checkout_url` |
| POST /me/membership/restore | | Membership |

Grant membership only from the payment provider's webhook, never because the app says so. Apple and Google require
their own in-app purchase for digital subscriptions, which needs a receipt-checking endpoint instead.

### Everything else
| Method and path | Request | Response |
|---|---|---|
| GET /notifications | | Notification[] newest first |
| POST /notifications/read-all | | none |
| POST /me/devices | `push_token`, `platform`: `ios` or `android` | none |
| GET /me/settings | | Settings |
| PUT /me/settings | Settings | none |
| GET /blocks | | Profile[] |
| POST /blocks | `user_id` | none |
| DELETE /blocks/:id | | none |
| POST /reports | `user_id` (null for a general report), `reason` | none |
| GET /shortlist | | Profile[] |
| PUT /shortlist/:id | | none |
| DELETE /shortlist/:id | | none |
| GET /support/messages | | SupportMessage[] oldest first |
| POST /support/messages | `text` | none |

## Still to do in the app once the server exists

1. Refresh the access token on 401.
2. Live chat delivery and read receipts (socket or push); today the thread reloads on open and pull-down.
3. Firebase Cloud Messaging / APNs, so `PushService.token()` returns a real token.
4. Open `checkout_url` (or add in-app purchase) and re-read the membership.
5. Universal links / app links for a web domain; today only `goldenmatch://app/<route>`.
