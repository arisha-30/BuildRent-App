# Flutter integration guide

The existing Flutter repository is unchanged. Use this guide when you implement your HTTP adapter later. The complete contract for **every endpoint**—method, full path/example URL, roles, headers, parameters, field limits/defaults, JSON request, success and error examples—is in [API reference](docs/API%20reference.md). Import the [Postman collection](postman/collections.json) and [environment](postman/environment.json) to try it before editing Dart.

## Connect and authenticate

Base URL is `http://localhost:3000/api/v1`. Register with POST `/auth/register` and `{firstName,lastName,email,password,role}`. role must be `customer` or `vendor`; login with POST `/auth/login` and `{email,password}`. Both responses are `{data:{account,accessToken,refreshToken,tokenType,expiresIn}}`. Registration immediately creates a session; you can use it or retain the current signup-then-login UI. `account.role` from the server determines customer/vendor routing; never infer it from the email or send it as authority.

Send these headers for protected JSON mutations:

```text
Authorization: Bearer <data.accessToken>
Content-Type: application/json
Accept: application/json
```

GET requests need Accept and Bearer only. Public equipment browsing/details and health routes need no Bearer. The access token expires after `expiresIn` seconds (900 by default). Store tokens using platform-appropriate secure storage; avoid plaintext SharedPreferences for durable refresh tokens.

On an expired access token, perform exactly one POST `/auth/refresh` with `{ "refreshToken": "<current refresh token>" }`. Atomically replace **both** tokens from its response. Queue concurrent API requests behind this single refresh, then retry them once. The old refresh token and old access session are revoked. Replaying an old refresh token revokes the family; do not run simultaneous refresh requests or blindly retry a refresh after an ambiguous network failure. If refresh fails with 401, clear credentials and sign in again.

POST `/auth/logout` with the current access token to revoke that device's session family immediately, then clear local account/token/UI state. Other devices remain signed in. If the access token expired, refresh first. GET `/auth/me` retrieves the authenticated Account. Profile screens can display it, but no profile-edit endpoint exists.

## Exact model mappings

### Account

`data.account` (auth) or `data` (GET me) maps directly to Account.fromJson: id, firstName, lastName, email, role. IDs are UUIDs rather than `demo-*` identifiers. No password/hash belongs in the Dart model.

### Equipment

| API field | Dart field / existing serialized key | Required adaptation |
|---|---|---|
| id | equipmentId; getter id; JSON id | use backend UUID |
| vendorId | vendorId | trust server, remove demo fallback |
| name | name | unchanged |
| imageUrl | photo; JSON photo | change model to explicit network URL or map during parsing |
| pricePerDay | pricePerDay; JSON price | map API pricePerDay to Dart pricePerDay; old fromJson expects price |
| rating | String rating | API null → empty string; optional legacy display only, no review claims |
| category/description/location/condition/available | same names | unchanged types |
| archivedAt | no current field | vendor-only UI may add archived state |
| vendor {id,firstName,lastName} | no nested model currently | details endpoint only, public vendor identity |
| createdAt/updatedAt | no current field | optional metadata |

`Images.equipment[photo]` and `Image.asset(e.image)` cannot display `imageUrl`. Replace that rendering with a network-image widget and loading/error fallback. Do not pass network URLs into the old Images key lookup or assume the old fromJson is compatible. Listing payloads accept HTTPS URLs syntactically and never fetch them from the backend. No upload endpoint is included.

### Booking

| API field | Dart field / old JSON key |
|---|---|
| id | id |
| customerId | customerId (required, no fallback) |
| customerEmail | customerEmail; old key customer |
| vendorId | vendorId; currently derived from equipment.vendorId |
| equipmentId | current live listing ID |
| equipment | immutable Equipment snapshot; apply Equipment mapping above |
| startDate / endDate | DateTime startDate/endDate; old keys start/end |
| status | exact Pending, Confirmed, Rejected, Active, Completed, Cancelled |
| totalAmount | totalAmount; old key total |
| pricePerDay / durationDays | agreed rate and inclusive duration, optional extra Dart fields |
| createdAt/updatedAt | optional metadata |

Parse `YYYY-MM-DD` as a local calendar date without converting it to another timezone. Send the chosen year/month/day, not `toUtc().toIso8601String()`. Server totals are integer PKR. Client calculations are only a preview; send equipmentId and dates, never a trusted price/total/customer/vendor ID. Show the returned snapshot/rate/total when confirming the submitted request. If listing rate changes before submission, the server uses the latest locked rate. Later edits do not change the booking snapshot.

### Availability and lists

List endpoints return `{data:[...],meta:{page,limit,total,totalPages}}`; unwrap data before mapping. Default page=1, limit=20 (max 100). Append or replace list state deliberately; do not assume one page is the full catalog. Query dates on public catalog filter availability; otherwise `available` describes the listing's manual switch, not a date-specific reservation result.

Blocks are `{id,equipmentId,startDate,endDate,reason,createdAt,updatedAt}` date intervals. For the vendor calendar, combine `/vendor/equipment/:id/blocks` with `/vendor/bookings?view=rentals`, filtering bookings to that equipment. Mark Confirmed/Active ranges Booked. Send single-day blocks for the current Flutter toggle behavior. Deleting a block removes its full interval; to remove only one day from a larger block, replace the remaining ranges, handling potential concurrent conflicts. These separate operations are not an atomic split endpoint.

## Replace local repositories later

Implement AuthRepository using register/login/logout above. Keep HTTP loading and duplicate-submit handling in the existing controllers; map API errors into AuthException. On startup restore a secure session, refresh if needed, fetch me, then route by server role. Clear identity-scoped cached data on account switch.

Replace RentalStore operations as follows:

| Current operation/screen | API operation |
|---|---|
| HomeController / AllEquipment search | GET equipment with q/category/location/date/price filters |
| equipment detail | GET equipment/:id |
| store.request | POST customer/bookings |
| customerBookings / booking details | GET customer/bookings and /:id |
| customer changeStatus | POST customer/bookings/:id/cancel |
| vendorEquipment | GET vendor/equipment |
| saveEquipment (new/edit/availability) | POST vendor/equipment or PATCH /:id |
| AdminDashboard | GET vendor/dashboard |
| vendorBookings / requests / rentals/history | GET vendor/bookings with status/view/q |
| vendor changeStatus | PATCH vendor/bookings/:id/status |
| blockDates / unblock | POST blocks / DELETE blocks/:blockId |
| retire equipment | POST vendor/equipment/:id/archive |

`admin`/`owner` class names in Dart still represent vendors. Delete unauthenticated demo-ID fallbacks in the future adapter. The server always enforces role/ownership; hiding buttons is not authorization. Do not optimistically treat a pending booking as a reservation. After a mutation, use the returned record and refresh affected lists/dashboard/calendar. No push notifications or realtime stream is included, so refetch on navigation/pull-to-refresh.

The app's favorites and theme can stay local. No SharedPreferences account, equipment, booking or block data is automatically uploaded. The backend's demo accounts are independent persisted records with UUIDs. The prototype's local password digest must be removed from production authentication; send a password over HTTPS to the API, which performs bcrypt verification.

## Error handling

All errors have `{error:{code,message,details?,requestId?}}`. Do not display raw server internals; message is safe to show. Map `details` by field for form validation.

| HTTP | Flutter handling |
|---|---|
| 400 INVALID_JSON | fix request serialization |
| 401 UNAUTHENTICATED | refresh once, then sign in if refresh fails |
| 401 INVALID_CREDENTIALS | show login error, do not loop refresh |
| 401 INVALID_REFRESH | clear session and sign in |
| 403 FORBIDDEN | role mismatch; show permission error, no refresh retry |
| 404 NOT_FOUND | missing/archived public listing or another owner's resource; refresh list |
| 409 DUPLICATE | duplicate normalized email or outstanding identical booking |
| 409 DATE_CONFLICT/UNAVAILABLE | dates/listing unavailable; refetch availability and ask for different dates |
| 409 INVALID_TRANSITION/ARCHIVED/ACTIVE_RENTALS | stale state or retirement restriction; reload record |
| 422 VALIDATION_ERROR | show field errors and correct request |
| 429 RATE_LIMITED | respect rate-limit headers; retry later |
| 503 NOT_READY | database unavailable (readiness route) |
| 500 INTERNAL_ERROR | show retry option, log requestId only |

Sample validation error: `{ "error": { "code": "VALIDATION_ERROR", "message": "Invalid request", "details": [{ "field": "pricePerDay", "message": "Invalid value" }] } }`. A wrong-role mutation returns 403, while another owner's valid UUID returns 404 deliberately.

## Complete journey

Run the Postman collection for executable current-date examples. In Dart the sequence is:

1. Vendor login with admin@gmail.com / admin123; save vendor token separately.
2. POST vendor/equipment with name, HTTPS imageUrl, category, description, location, condition, pricePerDay and available. Save returned id.
3. Customer login with user@gmail.com / user123; save customer token separately.
4. GET equipment, optionally with a valid date pair; GET equipment/:id.
5. POST customer/bookings with equipmentId, startDate and endDate (today or later). Save returned booking id and agreed total.
6. Vendor PATCH vendor/bookings/:id/status with `{ "status": "Confirmed" }`.
7. Vendor PATCH the same route with `{ "status": "Active" }`, then `{ "status": "Completed" }`.
8. Customer GET customer/bookings/:id sees Completed and the original snapshot/total.

The collection also creates a cancellable request, tests blocks, and demonstrates cross-role/ownership denial and conflicting approvals. Its negative requests intentionally expect 403, 404 or 409; those are passing assertions. Tokens never appear in the exported initial environment. Postman creates new demo workflow records on each run; the automated API suite cleans up its own fixtures.

## Localhost and devices

- Windows/macOS/Linux desktop app on the server machine: http://localhost:3000/api/v1.
- Android emulator on the server machine: http://10.0.2.2:3000/api/v1; bind HOST=0.0.0.0 if loopback forwarding requires it.
- Physical device: http://<computer-LAN-IP>:3000/api/v1 on the same trusted network, HOST=0.0.0.0 and a narrowly scoped OS firewall rule.
- Flutter web: add the exact dev-server origin (including port) to CORS_ORIGINS and restart the backend. Avoid wildcard origins.

Local HTTP may require platform-specific development network configuration. Production must use HTTPS. Do not add broad insecure-HTTP allowances to a release build. Database credentials and signing secrets never belong in the Flutter app.

<!-- GENERATED ENDPOINT CONTRACT -->

## Complete endpoint contract

Generated by `npm run docs`. Base URL: http://localhost:3000. JSON responses use data; errors use error. Examples are illustrative; use current dates in requests. Unknown JSON fields and query keys are rejected on validated payloads. Endpoints without a body ignore body content; they never use client identity fields. Public browsing is allowed without authentication. All protected resource lookups return 404 for another owner to avoid exposing record existence.

### GET /health

Liveness.

- Example URL: http://localhost:3000/health
- Allowed roles: public (any role or anonymous). Authentication: not required.
- Authorization: none; do not send a refresh token as Bearer.
- Headers: Accept: application/json.
- Path parameters: None.
- Query parameters: None; no pagination.
- Body fields: None.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": {
    "status": "ok"
  }
}
```

Errors for this endpoint:

No request fields or authorization to validate. Unexpected failures use the shared 500 envelope.

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### GET /ready

Database readiness.

- Example URL: http://localhost:3000/ready
- Allowed roles: public (any role or anonymous). Authentication: not required.
- Authorization: none; do not send a refresh token as Bearer.
- Headers: Accept: application/json.
- Path parameters: None.
- Query parameters: None; no pagination.
- Body fields: None.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": {
    "status": "ready"
  }
}
```

Errors for this endpoint:

HTTP 503:

```json
{
  "error": {
    "code": "NOT_READY",
    "message": "Database unavailable",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### POST /api/v1/auth/register

Register customer or vendor.

- Example URL: http://localhost:3000/api/v1/auth/register
- Allowed roles: public (any role or anonymous). Authentication: not required.
- Authorization: none; do not send a refresh token as Bearer.
- Headers: Accept: application/json; Content-Type: application/json.
- Path parameters: None.
- Query parameters: None; no pagination.
- Body fields: Required: firstName/lastName trimmed strings 1–80; email valid normalized address ≤254; password 8–72 characters and ≤72 UTF-8 bytes (not trimmed); role customer or vendor. No other roles or fields accepted. Demo legacy passwords are seed-only exceptions.

Request body:

```json
{
  "firstName": "New",
  "lastName": "Member",
  "email": "member@example.com",
  "password": "password123",
  "role": "customer"
}
```

Success: HTTP 201.

```json
{
  "data": {
    "account": {
      "id": "33333333-3333-4333-8333-333333333333",
      "firstName": "Shahla",
      "lastName": "Abbasi",
      "email": "user@gmail.com",
      "role": "customer"
    },
    "accessToken": "<access-token>",
    "refreshToken": "<96-character-hex-refresh-token>",
    "tokenType": "Bearer",
    "expiresIn": 900
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "body field",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 409:

```json
{
  "error": {
    "code": "DUPLICATE",
    "message": "An account or active booking with these details already exists",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### POST /api/v1/auth/login

Sign in.

- Example URL: http://localhost:3000/api/v1/auth/login
- Allowed roles: public (any role or anonymous). Authentication: not required.
- Authorization: none; do not send a refresh token as Bearer.
- Headers: Accept: application/json; Content-Type: application/json.
- Path parameters: None.
- Query parameters: None; no pagination.
- Body fields: Required: email valid string ≤254, trimmed and lowercased; password string 1–72. Role is loaded from the database.

Request body:

```json
{
  "email": "user@gmail.com",
  "password": "user123"
}
```

Success: HTTP 200.

```json
{
  "data": {
    "account": {
      "id": "33333333-3333-4333-8333-333333333333",
      "firstName": "Shahla",
      "lastName": "Abbasi",
      "email": "user@gmail.com",
      "role": "customer"
    },
    "accessToken": "<access-token>",
    "refreshToken": "<96-character-hex-refresh-token>",
    "tokenType": "Bearer",
    "expiresIn": 900
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "body field",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "INVALID_CREDENTIALS",
    "message": "Email or password is incorrect",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### POST /api/v1/auth/refresh

Rotate refresh token.

- Example URL: http://localhost:3000/api/v1/auth/refresh
- Allowed roles: public (any role or anonymous). Authentication: not required.
- Authorization: none; do not send a refresh token as Bearer.
- Headers: Accept: application/json; Content-Type: application/json.
- Path parameters: None.
- Query parameters: None; no pagination.
- Body fields: Required: refreshToken string, exactly 96 lowercase hexadecimal characters. Bearer token not required.

Request body:

```json
{
  "refreshToken": "{{customerRefreshToken}}"
}
```

Success: HTTP 200.

```json
{
  "data": {
    "account": {
      "id": "33333333-3333-4333-8333-333333333333",
      "firstName": "Shahla",
      "lastName": "Abbasi",
      "email": "user@gmail.com",
      "role": "customer"
    },
    "accessToken": "<access-token>",
    "refreshToken": "<96-character-hex-refresh-token>",
    "tokenType": "Bearer",
    "expiresIn": 900
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "body field",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "INVALID_REFRESH",
    "message": "Refresh token expired, revoked or reused",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### GET /api/v1/auth/me

Read own account.

- Example URL: http://localhost:3000/api/v1/auth/me
- Allowed roles: customer or vendor. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json.
- Path parameters: None.
- Query parameters: None; no pagination.
- Body fields: None.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": {
    "id": "33333333-3333-4333-8333-333333333333",
    "firstName": "Shahla",
    "lastName": "Abbasi",
    "email": "user@gmail.com",
    "role": "customer"
  }
}
```

Errors for this endpoint:

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### POST /api/v1/auth/logout

Revoke current session family.

- Example URL: http://localhost:3000/api/v1/auth/logout
- Allowed roles: customer or vendor. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json.
- Path parameters: None.
- Query parameters: None; no pagination.
- Body fields: None.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": {
    "message": "Logged out"
  }
}
```

Errors for this endpoint:

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### GET /api/v1/equipment

Browse equipment.

- Example URL: http://localhost:3000/api/v1/equipment
- Allowed roles: public (any role or anonymous). Authentication: not required.
- Authorization: none; do not send a refresh token as Bearer.
- Headers: Accept: application/json.
- Path parameters: None.
- Query parameters: page: integer, default 1, range 1–100000. limit: integer, default 20, range 1–100. Returns data array and meta {page,limit,total,totalPages}; no results gives totalPages=0. Stable ordering by createdAt descending then id ascending unless catalog sort supplied. Optional q: string 1–100, case-insensitive name/description search; category enum as equipment fields; location exact trimmed string 1–120; minPrice/maxPrice integer 0–1000000, min ≤ max; available true/false; startDate/endDate YYYY-MM-DD supplied together, end ≥ start, filters out blocked/Confirmed/Active dates and unavailable equipment; sort newest (default), priceAsc, priceDesc, name. Archived listings always excluded.
- Body fields: None.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": [
    {
      "id": "44444444-4444-4444-8444-000000000001",
      "vendorId": "11111111-1111-4111-8111-111111111111",
      "name": "20-ton Tracked Excavator",
      "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
      "category": "Excavators",
      "description": "Hydraulic excavator for foundations and grading.",
      "location": "Karachi",
      "condition": "Good",
      "pricePerDay": 15000,
      "rating": null,
      "available": true,
      "archivedAt": null,
      "createdAt": "2026-12-03T00:00:00.000Z",
      "updatedAt": "2026-12-03T00:00:00.000Z"
    }
  ],
  "meta": {
    "page": 1,
    "limit": 20,
    "total": 1,
    "totalPages": 1
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "query field",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### GET /api/v1/equipment/:id

Equipment and public vendor details.

- Example URL: http://localhost:3000/api/v1/equipment/44444444-4444-4444-8444-000000000001
- Allowed roles: public (any role or anonymous). Authentication: not required.
- Authorization: none; do not send a refresh token as Bearer.
- Headers: Accept: application/json.
- Path parameters: id: UUID of equipment.
- Query parameters: None; no pagination.
- Body fields: None.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": {
    "id": "44444444-4444-4444-8444-000000000001",
    "vendorId": "11111111-1111-4111-8111-111111111111",
    "name": "20-ton Tracked Excavator",
    "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
    "category": "Excavators",
    "description": "Hydraulic excavator for foundations and grading.",
    "location": "Karachi",
    "condition": "Good",
    "pricePerDay": 15000,
    "rating": null,
    "available": true,
    "archivedAt": null,
    "createdAt": "2026-12-03T00:00:00.000Z",
    "updatedAt": "2026-12-03T00:00:00.000Z",
    "vendor": {
      "id": "11111111-1111-4111-8111-111111111111",
      "firstName": "Ali",
      "lastName": "Builders"
    }
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "id",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 404:

```json
{
  "error": {
    "code": "NOT_FOUND",
    "message": "Resource not found",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### POST /api/v1/customer/bookings

Request rental.

- Example URL: http://localhost:3000/api/v1/customer/bookings
- Allowed roles: customer. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json; Content-Type: application/json.
- Path parameters: None.
- Query parameters: None; no pagination.
- Body fields: Required: equipmentId UUID; startDate/endDate real YYYY-MM-DD dates, start ≥ today in BUSINESS_TIMEZONE, end ≥ start, inclusive duration ≤365 days. No total, rate, customerId or vendorId accepted.

Request body:

```json
{
  "equipmentId": "{{equipmentId}}",
  "startDate": "{{startDate}}",
  "endDate": "{{endDate}}"
}
```

Success: HTTP 201.

```json
{
  "data": {
    "id": "55555555-5555-4555-8555-000000000001",
    "customerId": "33333333-3333-4333-8333-333333333333",
    "customerEmail": "user@gmail.com",
    "vendorId": "11111111-1111-4111-8111-111111111111",
    "equipmentId": "44444444-4444-4444-8444-000000000001",
    "equipment": {
      "id": "44444444-4444-4444-8444-000000000001",
      "vendorId": "11111111-1111-4111-8111-111111111111",
      "name": "20-ton Tracked Excavator",
      "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
      "category": "Excavators",
      "description": "Hydraulic excavator for foundations and grading.",
      "location": "Karachi",
      "condition": "Good",
      "pricePerDay": 15000,
      "rating": null,
      "available": true,
      "archivedAt": null,
      "createdAt": "2026-12-03T00:00:00.000Z",
      "updatedAt": "2026-12-03T00:00:00.000Z"
    },
    "startDate": "2026-12-10",
    "endDate": "2026-12-12",
    "status": "Pending",
    "pricePerDay": 15000,
    "durationDays": 3,
    "totalAmount": 45000,
    "createdAt": "2026-12-03T00:00:00.000Z",
    "updatedAt": "2026-12-03T00:00:00.000Z"
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "body field",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "customer role required",
    "requestId": "<request-id>"
  }
}
```

HTTP 409:

```json
{
  "error": {
    "code": "DATE_CONFLICT",
    "message": "Selected dates overlap a rental or availability block",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### GET /api/v1/customer/bookings

List own bookings.

- Example URL: http://localhost:3000/api/v1/customer/bookings
- Allowed roles: customer. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json.
- Path parameters: None.
- Query parameters: page: integer, default 1, range 1–100000. limit: integer, default 20, range 1–100. Returns data array and meta {page,limit,total,totalPages}; no results gives totalPages=0. Stable ordering by createdAt descending then id ascending unless catalog sort supplied. Optional status: Pending/Confirmed/Rejected/Active/Completed/Cancelled; q string 1–100 searches snapshot name or customer email; view all (default), rentals (Confirmed/Active only), history (all statuses, matching Flutter history screen). status intersects view.
- Body fields: None.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": [
    {
      "id": "55555555-5555-4555-8555-000000000001",
      "customerId": "33333333-3333-4333-8333-333333333333",
      "customerEmail": "user@gmail.com",
      "vendorId": "11111111-1111-4111-8111-111111111111",
      "equipmentId": "44444444-4444-4444-8444-000000000001",
      "equipment": {
        "id": "44444444-4444-4444-8444-000000000001",
        "vendorId": "11111111-1111-4111-8111-111111111111",
        "name": "20-ton Tracked Excavator",
        "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
        "category": "Excavators",
        "description": "Hydraulic excavator for foundations and grading.",
        "location": "Karachi",
        "condition": "Good",
        "pricePerDay": 15000,
        "rating": null,
        "available": true,
        "archivedAt": null,
        "createdAt": "2026-12-03T00:00:00.000Z",
        "updatedAt": "2026-12-03T00:00:00.000Z"
      },
      "startDate": "2026-12-10",
      "endDate": "2026-12-12",
      "status": "Pending",
      "pricePerDay": 15000,
      "durationDays": 3,
      "totalAmount": 45000,
      "createdAt": "2026-12-03T00:00:00.000Z",
      "updatedAt": "2026-12-03T00:00:00.000Z"
    }
  ],
  "meta": {
    "page": 1,
    "limit": 20,
    "total": 1,
    "totalPages": 1
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "query field",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "customer role required",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### GET /api/v1/customer/bookings/:id

Read own booking.

- Example URL: http://localhost:3000/api/v1/customer/bookings/55555555-5555-4555-8555-000000000001
- Allowed roles: customer. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json.
- Path parameters: id: UUID of booking.
- Query parameters: None; no pagination.
- Body fields: None.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": {
    "id": "55555555-5555-4555-8555-000000000001",
    "customerId": "33333333-3333-4333-8333-333333333333",
    "customerEmail": "user@gmail.com",
    "vendorId": "11111111-1111-4111-8111-111111111111",
    "equipmentId": "44444444-4444-4444-8444-000000000001",
    "equipment": {
      "id": "44444444-4444-4444-8444-000000000001",
      "vendorId": "11111111-1111-4111-8111-111111111111",
      "name": "20-ton Tracked Excavator",
      "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
      "category": "Excavators",
      "description": "Hydraulic excavator for foundations and grading.",
      "location": "Karachi",
      "condition": "Good",
      "pricePerDay": 15000,
      "rating": null,
      "available": true,
      "archivedAt": null,
      "createdAt": "2026-12-03T00:00:00.000Z",
      "updatedAt": "2026-12-03T00:00:00.000Z"
    },
    "startDate": "2026-12-10",
    "endDate": "2026-12-12",
    "status": "Pending",
    "pricePerDay": 15000,
    "durationDays": 3,
    "totalAmount": 45000,
    "createdAt": "2026-12-03T00:00:00.000Z",
    "updatedAt": "2026-12-03T00:00:00.000Z"
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "id",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "customer role required",
    "requestId": "<request-id>"
  }
}
```

HTTP 404:

```json
{
  "error": {
    "code": "NOT_FOUND",
    "message": "Resource not found",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### POST /api/v1/customer/bookings/:id/cancel

Cancel own pending or confirmed booking.

- Example URL: http://localhost:3000/api/v1/customer/bookings/55555555-5555-4555-8555-000000000001/cancel
- Allowed roles: customer. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json.
- Path parameters: id: UUID of booking.
- Query parameters: None; no pagination.
- Body fields: None.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": {
    "id": "55555555-5555-4555-8555-000000000001",
    "customerId": "33333333-3333-4333-8333-333333333333",
    "customerEmail": "user@gmail.com",
    "vendorId": "11111111-1111-4111-8111-111111111111",
    "equipmentId": "44444444-4444-4444-8444-000000000001",
    "equipment": {
      "id": "44444444-4444-4444-8444-000000000001",
      "vendorId": "11111111-1111-4111-8111-111111111111",
      "name": "20-ton Tracked Excavator",
      "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
      "category": "Excavators",
      "description": "Hydraulic excavator for foundations and grading.",
      "location": "Karachi",
      "condition": "Good",
      "pricePerDay": 15000,
      "rating": null,
      "available": true,
      "archivedAt": null,
      "createdAt": "2026-12-03T00:00:00.000Z",
      "updatedAt": "2026-12-03T00:00:00.000Z"
    },
    "startDate": "2026-12-10",
    "endDate": "2026-12-12",
    "status": "Cancelled",
    "pricePerDay": 15000,
    "durationDays": 3,
    "totalAmount": 45000,
    "createdAt": "2026-12-03T00:00:00.000Z",
    "updatedAt": "2026-12-03T00:00:00.000Z"
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "id",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "customer role required",
    "requestId": "<request-id>"
  }
}
```

HTTP 404:

```json
{
  "error": {
    "code": "NOT_FOUND",
    "message": "Resource not found",
    "requestId": "<request-id>"
  }
}
```

HTTP 409:

```json
{
  "error": {
    "code": "DATE_CONFLICT",
    "message": "Selected dates overlap a rental or availability block",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### GET /api/v1/vendor/dashboard

Vendor dashboard.

- Example URL: http://localhost:3000/api/v1/vendor/dashboard
- Allowed roles: vendor. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json.
- Path parameters: None.
- Query parameters: None; no pagination.
- Body fields: None.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": {
    "equipmentCount": 4,
    "pendingRequests": 1,
    "activeRentals": 0,
    "bookingsByStatus": {
      "Pending": 1,
      "Confirmed": 1,
      "Rejected": 0,
      "Active": 0,
      "Completed": 0,
      "Cancelled": 0
    },
    "recentRequests": [
      {
        "id": "55555555-5555-4555-8555-000000000001",
        "customerId": "33333333-3333-4333-8333-333333333333",
        "customerEmail": "user@gmail.com",
        "vendorId": "11111111-1111-4111-8111-111111111111",
        "equipmentId": "44444444-4444-4444-8444-000000000001",
        "equipment": {
          "id": "44444444-4444-4444-8444-000000000001",
          "vendorId": "11111111-1111-4111-8111-111111111111",
          "name": "20-ton Tracked Excavator",
          "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
          "category": "Excavators",
          "description": "Hydraulic excavator for foundations and grading.",
          "location": "Karachi",
          "condition": "Good",
          "pricePerDay": 15000,
          "rating": null,
          "available": true,
          "archivedAt": null,
          "createdAt": "2026-12-03T00:00:00.000Z",
          "updatedAt": "2026-12-03T00:00:00.000Z"
        },
        "startDate": "2026-12-10",
        "endDate": "2026-12-12",
        "status": "Pending",
        "pricePerDay": 15000,
        "durationDays": 3,
        "totalAmount": 45000,
        "createdAt": "2026-12-03T00:00:00.000Z",
        "updatedAt": "2026-12-03T00:00:00.000Z"
      }
    ]
  }
}
```

Errors for this endpoint:

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "vendor role required",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### GET /api/v1/vendor/equipment

List own inventory.

- Example URL: http://localhost:3000/api/v1/vendor/equipment
- Allowed roles: vendor. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json.
- Path parameters: None.
- Query parameters: page: integer, default 1, range 1–100000. limit: integer, default 20, range 1–100. Returns data array and meta {page,limit,total,totalPages}; no results gives totalPages=0. Stable ordering by createdAt descending then id ascending unless catalog sort supplied. Optional archived: true/false, default false. true selects only archived listings; false selects only non-archived listings.
- Body fields: None.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": [
    {
      "id": "44444444-4444-4444-8444-000000000001",
      "vendorId": "11111111-1111-4111-8111-111111111111",
      "name": "20-ton Tracked Excavator",
      "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
      "category": "Excavators",
      "description": "Hydraulic excavator for foundations and grading.",
      "location": "Karachi",
      "condition": "Good",
      "pricePerDay": 15000,
      "rating": null,
      "available": true,
      "archivedAt": null,
      "createdAt": "2026-12-03T00:00:00.000Z",
      "updatedAt": "2026-12-03T00:00:00.000Z"
    }
  ],
  "meta": {
    "page": 1,
    "limit": 20,
    "total": 1,
    "totalPages": 1
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "query field",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "vendor role required",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### POST /api/v1/vendor/equipment

Add equipment.

- Example URL: http://localhost:3000/api/v1/vendor/equipment
- Allowed roles: vendor. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json; Content-Type: application/json.
- Path parameters: None.
- Query parameters: None; no pagination.
- Body fields: Required: name string 1–120; imageUrl HTTPS URL ≤2048; category one of Excavators, Drills, Concrete Mixers, Scaffolding, Welding Machines, Safety Gear, Cranes; description string 1–5000; location string 1–120; condition Excellent/Good/Fair; pricePerDay integer 1–1000000 (whole PKR). Optional: available boolean, default true. All text trimmed except URL. rating is read-only nullable legacy display data. vendorId, id, archivedAt are server-managed.

Request body:

```json
{
  "name": "20-ton Tracked Excavator",
  "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
  "category": "Excavators",
  "description": "Hydraulic excavator for foundations and grading.",
  "location": "Karachi",
  "condition": "Good",
  "pricePerDay": 15000,
  "available": true
}
```

Success: HTTP 201.

```json
{
  "data": {
    "id": "44444444-4444-4444-8444-000000000001",
    "vendorId": "11111111-1111-4111-8111-111111111111",
    "name": "20-ton Tracked Excavator",
    "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
    "category": "Excavators",
    "description": "Hydraulic excavator for foundations and grading.",
    "location": "Karachi",
    "condition": "Good",
    "pricePerDay": 15000,
    "rating": null,
    "available": true,
    "archivedAt": null,
    "createdAt": "2026-12-03T00:00:00.000Z",
    "updatedAt": "2026-12-03T00:00:00.000Z"
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "body field",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "vendor role required",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### GET /api/v1/vendor/equipment/:id

Read own listing including archived.

- Example URL: http://localhost:3000/api/v1/vendor/equipment/44444444-4444-4444-8444-000000000001
- Allowed roles: vendor. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json.
- Path parameters: id: UUID of equipment.
- Query parameters: None; no pagination.
- Body fields: None.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": {
    "id": "44444444-4444-4444-8444-000000000001",
    "vendorId": "11111111-1111-4111-8111-111111111111",
    "name": "20-ton Tracked Excavator",
    "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
    "category": "Excavators",
    "description": "Hydraulic excavator for foundations and grading.",
    "location": "Karachi",
    "condition": "Good",
    "pricePerDay": 15000,
    "rating": null,
    "available": true,
    "archivedAt": null,
    "createdAt": "2026-12-03T00:00:00.000Z",
    "updatedAt": "2026-12-03T00:00:00.000Z"
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "id",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "vendor role required",
    "requestId": "<request-id>"
  }
}
```

HTTP 404:

```json
{
  "error": {
    "code": "NOT_FOUND",
    "message": "Resource not found",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### PATCH /api/v1/vendor/equipment/:id

Edit listing or toggle availability.

- Example URL: http://localhost:3000/api/v1/vendor/equipment/44444444-4444-4444-8444-000000000001
- Allowed roles: vendor. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json; Content-Type: application/json.
- Path parameters: id: UUID of equipment.
- Query parameters: None; no pagination.
- Body fields: At least one field required. All fields from Add equipment are optional here with identical types and limits. Unknown fields rejected. Required: name string 1–120; imageUrl HTTPS URL ≤2048; category one of Excavators, Drills, Concrete Mixers, Scaffolding, Welding Machines, Safety Gear, Cranes; description string 1–5000; location string 1–120; condition Excellent/Good/Fair; pricePerDay integer 1–1000000 (whole PKR). Optional: available boolean, default true. All text trimmed except URL. rating is read-only nullable legacy display data. vendorId, id, archivedAt are server-managed.

Request body:

```json
{
  "pricePerDay": 16000,
  "available": true
}
```

Success: HTTP 200.

```json
{
  "data": {
    "id": "44444444-4444-4444-8444-000000000001",
    "vendorId": "11111111-1111-4111-8111-111111111111",
    "name": "20-ton Tracked Excavator",
    "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
    "category": "Excavators",
    "description": "Hydraulic excavator for foundations and grading.",
    "location": "Karachi",
    "condition": "Good",
    "pricePerDay": 16000,
    "rating": null,
    "available": true,
    "archivedAt": null,
    "createdAt": "2026-12-03T00:00:00.000Z",
    "updatedAt": "2026-12-03T00:00:00.000Z"
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "body field",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "vendor role required",
    "requestId": "<request-id>"
  }
}
```

HTTP 404:

```json
{
  "error": {
    "code": "NOT_FOUND",
    "message": "Resource not found",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### POST /api/v1/vendor/equipment/:id/archive

Archive retired listing.

- Example URL: http://localhost:3000/api/v1/vendor/equipment/44444444-4444-4444-8444-000000000001/archive
- Allowed roles: vendor. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json.
- Path parameters: id: UUID of equipment.
- Query parameters: None; no pagination.
- Body fields: No body. Returns 409 while Confirmed/Active rentals remain. Pending requests become Rejected. Historical snapshots remain unchanged. Repeated archive is idempotent.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": {
    "id": "44444444-4444-4444-8444-000000000001",
    "vendorId": "11111111-1111-4111-8111-111111111111",
    "name": "20-ton Tracked Excavator",
    "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
    "category": "Excavators",
    "description": "Hydraulic excavator for foundations and grading.",
    "location": "Karachi",
    "condition": "Good",
    "pricePerDay": 15000,
    "rating": null,
    "available": false,
    "archivedAt": "2026-12-03T00:00:00.000Z",
    "createdAt": "2026-12-03T00:00:00.000Z",
    "updatedAt": "2026-12-03T00:00:00.000Z"
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "id",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "vendor role required",
    "requestId": "<request-id>"
  }
}
```

HTTP 404:

```json
{
  "error": {
    "code": "NOT_FOUND",
    "message": "Resource not found",
    "requestId": "<request-id>"
  }
}
```

HTTP 409:

```json
{
  "error": {
    "code": "DATE_CONFLICT",
    "message": "Selected dates overlap a rental or availability block",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### GET /api/v1/vendor/bookings

Vendor requests, rentals and history.

- Example URL: http://localhost:3000/api/v1/vendor/bookings
- Allowed roles: vendor. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json.
- Path parameters: None.
- Query parameters: page: integer, default 1, range 1–100000. limit: integer, default 20, range 1–100. Returns data array and meta {page,limit,total,totalPages}; no results gives totalPages=0. Stable ordering by createdAt descending then id ascending unless catalog sort supplied. Optional status: Pending/Confirmed/Rejected/Active/Completed/Cancelled; q string 1–100 searches snapshot name or customer email; view all (default), rentals (Confirmed/Active only), history (all statuses, matching Flutter history screen). status intersects view.
- Body fields: None.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": [
    {
      "id": "55555555-5555-4555-8555-000000000001",
      "customerId": "33333333-3333-4333-8333-333333333333",
      "customerEmail": "user@gmail.com",
      "vendorId": "11111111-1111-4111-8111-111111111111",
      "equipmentId": "44444444-4444-4444-8444-000000000001",
      "equipment": {
        "id": "44444444-4444-4444-8444-000000000001",
        "vendorId": "11111111-1111-4111-8111-111111111111",
        "name": "20-ton Tracked Excavator",
        "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
        "category": "Excavators",
        "description": "Hydraulic excavator for foundations and grading.",
        "location": "Karachi",
        "condition": "Good",
        "pricePerDay": 15000,
        "rating": null,
        "available": true,
        "archivedAt": null,
        "createdAt": "2026-12-03T00:00:00.000Z",
        "updatedAt": "2026-12-03T00:00:00.000Z"
      },
      "startDate": "2026-12-10",
      "endDate": "2026-12-12",
      "status": "Pending",
      "pricePerDay": 15000,
      "durationDays": 3,
      "totalAmount": 45000,
      "createdAt": "2026-12-03T00:00:00.000Z",
      "updatedAt": "2026-12-03T00:00:00.000Z"
    }
  ],
  "meta": {
    "page": 1,
    "limit": 20,
    "total": 1,
    "totalPages": 1
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "query field",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "vendor role required",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### GET /api/v1/vendor/bookings/:id

Read vendor booking.

- Example URL: http://localhost:3000/api/v1/vendor/bookings/55555555-5555-4555-8555-000000000001
- Allowed roles: vendor. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json.
- Path parameters: id: UUID of booking.
- Query parameters: None; no pagination.
- Body fields: None.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": {
    "id": "55555555-5555-4555-8555-000000000001",
    "customerId": "33333333-3333-4333-8333-333333333333",
    "customerEmail": "user@gmail.com",
    "vendorId": "11111111-1111-4111-8111-111111111111",
    "equipmentId": "44444444-4444-4444-8444-000000000001",
    "equipment": {
      "id": "44444444-4444-4444-8444-000000000001",
      "vendorId": "11111111-1111-4111-8111-111111111111",
      "name": "20-ton Tracked Excavator",
      "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
      "category": "Excavators",
      "description": "Hydraulic excavator for foundations and grading.",
      "location": "Karachi",
      "condition": "Good",
      "pricePerDay": 15000,
      "rating": null,
      "available": true,
      "archivedAt": null,
      "createdAt": "2026-12-03T00:00:00.000Z",
      "updatedAt": "2026-12-03T00:00:00.000Z"
    },
    "startDate": "2026-12-10",
    "endDate": "2026-12-12",
    "status": "Pending",
    "pricePerDay": 15000,
    "durationDays": 3,
    "totalAmount": 45000,
    "createdAt": "2026-12-03T00:00:00.000Z",
    "updatedAt": "2026-12-03T00:00:00.000Z"
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "id",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "vendor role required",
    "requestId": "<request-id>"
  }
}
```

HTTP 404:

```json
{
  "error": {
    "code": "NOT_FOUND",
    "message": "Resource not found",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### PATCH /api/v1/vendor/bookings/:id/status

Approve, reject, start or complete.

- Example URL: http://localhost:3000/api/v1/vendor/bookings/55555555-5555-4555-8555-000000000001/status
- Allowed roles: vendor. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json; Content-Type: application/json.
- Path parameters: id: UUID of booking.
- Query parameters: None; no pagination.
- Body fields: Required: status exactly Confirmed, Rejected, Active or Completed. Valid transitions: Pending→Confirmed/Rejected; Confirmed→Active; Active→Completed. Approval rechecks availability and start date. Other transitions return 409. No calendar gating on handover/return beyond state transitions, matching Flutter.

Request body:

```json
{
  "status": "Confirmed"
}
```

Success: HTTP 200.

```json
{
  "data": {
    "id": "55555555-5555-4555-8555-000000000001",
    "customerId": "33333333-3333-4333-8333-333333333333",
    "customerEmail": "user@gmail.com",
    "vendorId": "11111111-1111-4111-8111-111111111111",
    "equipmentId": "44444444-4444-4444-8444-000000000001",
    "equipment": {
      "id": "44444444-4444-4444-8444-000000000001",
      "vendorId": "11111111-1111-4111-8111-111111111111",
      "name": "20-ton Tracked Excavator",
      "imageUrl": "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
      "category": "Excavators",
      "description": "Hydraulic excavator for foundations and grading.",
      "location": "Karachi",
      "condition": "Good",
      "pricePerDay": 15000,
      "rating": null,
      "available": true,
      "archivedAt": null,
      "createdAt": "2026-12-03T00:00:00.000Z",
      "updatedAt": "2026-12-03T00:00:00.000Z"
    },
    "startDate": "2026-12-10",
    "endDate": "2026-12-12",
    "status": "Confirmed",
    "pricePerDay": 15000,
    "durationDays": 3,
    "totalAmount": 45000,
    "createdAt": "2026-12-03T00:00:00.000Z",
    "updatedAt": "2026-12-03T00:00:00.000Z"
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "body field",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "vendor role required",
    "requestId": "<request-id>"
  }
}
```

HTTP 404:

```json
{
  "error": {
    "code": "NOT_FOUND",
    "message": "Resource not found",
    "requestId": "<request-id>"
  }
}
```

HTTP 409:

```json
{
  "error": {
    "code": "DATE_CONFLICT",
    "message": "Selected dates overlap a rental or availability block",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### GET /api/v1/vendor/equipment/:id/blocks

List availability blocks.

- Example URL: http://localhost:3000/api/v1/vendor/equipment/44444444-4444-4444-8444-000000000001/blocks
- Allowed roles: vendor. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json.
- Path parameters: id: UUID of equipment.
- Query parameters: page: integer, default 1, range 1–100000. limit: integer, default 20, range 1–100. Returns data array and meta {page,limit,total,totalPages}; no results gives totalPages=0. Stable ordering by createdAt descending then id ascending unless catalog sort supplied. Optional startDate/endDate: YYYY-MM-DD, supplied together, end ≥ start; returns blocks overlapping that range. Use vendor bookings with view=rentals for Booked calendar dates.
- Body fields: None.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": [
    {
      "id": "66666666-6666-4666-8666-000000000001",
      "equipmentId": "44444444-4444-4444-8444-000000000001",
      "startDate": "2026-12-20",
      "endDate": "2026-12-21",
      "reason": "Maintenance",
      "createdAt": "2026-12-03T00:00:00.000Z",
      "updatedAt": "2026-12-03T00:00:00.000Z"
    }
  ],
  "meta": {
    "page": 1,
    "limit": 20,
    "total": 1,
    "totalPages": 1
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "query field",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "vendor role required",
    "requestId": "<request-id>"
  }
}
```

HTTP 404:

```json
{
  "error": {
    "code": "NOT_FOUND",
    "message": "Resource not found",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### POST /api/v1/vendor/equipment/:id/blocks

Block date range.

- Example URL: http://localhost:3000/api/v1/vendor/equipment/44444444-4444-4444-8444-000000000001/blocks
- Allowed roles: vendor. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json; Content-Type: application/json.
- Path parameters: id: UUID of equipment.
- Query parameters: None; no pagination.
- Body fields: Required: startDate/endDate YYYY-MM-DD, start ≥ today, end ≥ start, ≤365 inclusive days. Optional reason string ≤300, default empty. Overlapping blocks or Confirmed/Active bookings return 409.

Request body:

```json
{
  "startDate": "{{blockStartDate}}",
  "endDate": "{{blockEndDate}}",
  "reason": "Maintenance"
}
```

Success: HTTP 201.

```json
{
  "data": {
    "id": "66666666-6666-4666-8666-000000000001",
    "equipmentId": "44444444-4444-4444-8444-000000000001",
    "startDate": "2026-12-20",
    "endDate": "2026-12-21",
    "reason": "Maintenance",
    "createdAt": "2026-12-03T00:00:00.000Z",
    "updatedAt": "2026-12-03T00:00:00.000Z"
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "body field",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "vendor role required",
    "requestId": "<request-id>"
  }
}
```

HTTP 404:

```json
{
  "error": {
    "code": "NOT_FOUND",
    "message": "Resource not found",
    "requestId": "<request-id>"
  }
}
```

HTTP 409:

```json
{
  "error": {
    "code": "DATE_CONFLICT",
    "message": "Selected dates overlap a rental or availability block",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

### DELETE /api/v1/vendor/equipment/:id/blocks/:blockId

Remove entire availability block.

- Example URL: http://localhost:3000/api/v1/vendor/equipment/44444444-4444-4444-8444-000000000001/blocks/66666666-6666-4666-8666-000000000001
- Allowed roles: vendor. Authentication: required.
- Authorization: `Authorization: Bearer <accessToken>`.
- Headers: Accept: application/json.
- Path parameters: id: UUID of equipment; blockId: UUID of block belonging to that equipment.
- Query parameters: None; no pagination.
- Body fields: No body. Deletes the whole block; to unblock one day within a range, remove the block then create the remaining ranges. Each new block is revalidated.

Request body (not sent):

```json
{}
```

Success: HTTP 200.

```json
{
  "data": {
    "message": "Availability block removed"
  }
}
```

Errors for this endpoint:

HTTP 422:

```json
{
  "error": {
    "code": "VALIDATION_ERROR",
    "message": "Invalid request",
    "details": [
      {
        "field": "id",
        "message": "Invalid value"
      }
    ],
    "requestId": "<request-id>"
  }
}
```

HTTP 401:

```json
{
  "error": {
    "code": "UNAUTHENTICATED",
    "message": "Invalid or expired access token",
    "requestId": "<request-id>"
  }
}
```

HTTP 403:

```json
{
  "error": {
    "code": "FORBIDDEN",
    "message": "vendor role required",
    "requestId": "<request-id>"
  }
}
```

HTTP 404:

```json
{
  "error": {
    "code": "NOT_FOUND",
    "message": "Resource not found",
    "requestId": "<request-id>"
  }
}
```

HTTP 409:

```json
{
  "error": {
    "code": "DATE_CONFLICT",
    "message": "Selected dates overlap a rental or availability block",
    "requestId": "<request-id>"
  }
}
```

All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.

