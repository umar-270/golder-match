# Golden Match API guide

**Auth**, **own profile** and **discovery** are connected and match the existing server. Everything else below is the app's earlier proposal,
is not called yet, and will be changed to match the server when each feature is connected.

## Rules for every endpoint

- JSON over HTTPS, UTF-8. Dates are ISO-8601 (UTC); `birth_date` is `YYYY-MM-DD`.
- Signed-in calls send `Authorization: Bearer <token>`.
- Success is any 2xx. An empty body is allowed where no response is listed.
- Errors use a 4xx/5xx status and `{"message": "Shown to the member", "code": "OPTIONAL"}`.
- The app gives up after 20 seconds.
- Validate everything again on the server. App-side checks are only for convenience.

The app signs out on HTTP 401, on 403 `ACCOUNT_SUSPENDED`, and on 403 with the message `Invalid or expired token`,
when the call carried a token.

## Objects

### User
`id` number (kept as text in the app), `email` string|null, `phone` string|null.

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

### Auth (connected)
Paths start with `/api/auth`. Codes have 4 digits, last 10 minutes and can be re-sent after 60 seconds.
Passwords have at least 6 characters. The token is a JWT that lasts 7 days; there is no refresh and no logout call.

| Method and path | Request | Response |
|---|---|---|
| POST /send-otp | `email` | none; same answer when the email is already registered |
| POST /verify-register | `email`, `phone` (`+` and country code), `password`, `otp` | 201 `token`, `user` |
| POST /login | `email`, `password` | `token`, `user` |
| POST /google-auth | `idToken`, `googleId` (optional) | `token`, `isNewUser`, `user`. **No button in the app yet** |
| POST /forgot-password | `email` | none |
| POST /verify-reset-password | `email`, `otp`, `newPassword` | none; ends older sessions |
| DELETE /delete-account/:userId | | none |

### Own profile (connected)
| Method and path | Request | Response |
|---|---|---|
| GET /api/profile/me | | `profile`, or 404 before setup |
| POST /api/profile/create | form: fields below, `preferences` (JSON, `gender_pref`), files `primary_image` (1), `gallery_images` (up to 5) | 201; 409 when it exists |
| PUT /api/profile/update | same form without `gender`; an empty value clears a field; uploaded gallery photos replace the gallery | 200 |
| GET /api/interests | | `data`: `id`, `name` |
| POST /api/profile/verify | form: file `selfie` | 200; 409 when pending or verified |
| GET /api/profile/verification | | `data.verification_status` |

Fields: `full_name`, `dob`, `gender` (`male` `female` `other`; LGBTQ+ is sent as `other`), `bio`, `location` (city),
`latitude` + `longitude`, `occupation`, `relationship_status`, `height` (**metres, to be confirmed by the backend**),
`looking_for`, `body_type`, `appearance`, `english_level`, `race_ethnicity`, `smoking`, `kids`, `languages` (JSON array),
`interests` (JSON array of ids). Allowed values are in `profile_mapper.dart`.
Education, net worth and Telegram have no server field and stay on the device.

### Discovery (connected)
| Method and path | Request | Response |
|---|---|---|
| GET /api/discover/profiles | query: `page`, `limit` (up to 50) | `profiles`, `pagination.totalRecords`, `pagination.hasNextPage` |
| GET /api/profile/:profileId | | `profile`; 404 when missing or blocked |

A member's `id` here is a **profile id**, not the user id from sign-in. The server picks the opposite gender, the saved
age range and distance (50 km unless changed), and sends `distance_km` instead of a position.
It has no search, so search and filters run in the app over the pages loaded so far.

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
