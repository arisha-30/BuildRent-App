# Current database setup

The backend now uses your existing PostgreSQL server at localhost:5432, database **build_rent_dev**, schema **buildrent**. Existing public-schema tables are preserved. In pgAdmin refresh Databases → build_rent_dev → Schemas → buildrent → Tables. The dedicated project cluster has been retired. Do not run db:local.

Start only the backend with `npm start`; HTTP port is **3000**. `.env` contains the connection URL and matching DB fields; the DB fields configure Sequelize. DEMO_* username/email/role values are reference information, not authorization overrides. Roles always come from accounts in PostgreSQL.

Tests use build_rent_api_test_db on the same server.

## Original implementation documentation (historical cluster setup below is superseded)

# BuildRent backend

Runnable JavaScript API for the existing Flutter/GetX BuildRent app, using Node.js, Express 5, PostgreSQL and Sequelize 6 migrations. Customers discover equipment and request rentals; vendors own listings and manage their own requests, rentals and availability. `admin@gmail.com` is a **vendor**, never a platform administrator.

The Flutter repository at `../build_rent_proj` was inspected and left unchanged. No reviews, earnings, messaging, notifications, settings, profile editing or platform administration modules are included.

## Start locally

Requires Node.js 22+ and PostgreSQL. Tested versions and results are recorded in [verification](docs/verification.md).

```powershell
cd "C:\Users\Arisha\Desktop\BUILD RENT\build_rent_backend"
npm ci
npm run db:local
npm run db:create
npm run migrate
npm run seed
npm start
```

API: `http://localhost:3000`; versioned resources: `http://localhost:3000/api/v1`. Use `npm run dev` for watch mode. `npm start` does not migrate or seed automatically. The API defaults to loopback; set `HOST=0.0.0.0` only when testing a physical device on your trusted LAN.

This workspace has a project-owned PostgreSQL cluster in `.local-postgres/data`, listening on **127.0.0.1:55432**, separate from installed PostgreSQL services. `npm run db:local` initializes it only when absent, using SCRAM password authentication and generated secrets; otherwise it starts the existing cluster. `npm run db:stop` stops only this cluster. Its data directory is ignored by Git. Do not delete it to reset data.

The initialization script defaults to the configured Windows `PG_BIN` directory. On another machine, set `PG_BIN` to its PostgreSQL binaries, or use an existing server and skip `db:local`. For an existing server, copy `.env.example` to `.env`, replace all placeholders, set connection details, and generate a random access secret (at least 48 characters). `db:create` needs CREATEDB permission; application use needs table access, and migrations need schema DDL access. The dedicated local role is a cluster owner for development; production should use separate migration and restricted application roles.

## Environment

`.env` contains local generated secrets and is excluded from Git. `.env.example` is safe to share. Never copy actual secrets into Postman or documentation.

| Variable | Purpose/default |
|---|---|
| NODE_ENV | development, test, production |
| HOST / PORT | HTTP bind address / 3000 |
| DB_HOST / DB_PORT | PostgreSQL address / project cluster port 55432 |
| DB_NAME | development database `build_rent_db` |
| DB_TEST_NAME | isolated `build_rent_test_db`, must contain `_test` |
| DB_USER / DB_PASSWORD | authorized database role and password |
| DB_SSL | true enables TLS with certificate verification; false for local cluster |
| ACCESS_TOKEN_SECRET | random secret ≥48 characters; no default |
| ACCESS_TOKEN_SECONDS | 60–3600, default 900 (15 minutes) |
| REFRESH_TOKEN_DAYS | 1–90, default 30 |
| CORS_ORIGINS | comma-separated exact allowed browser origins |
| BUSINESS_TIMEZONE | default Asia/Karachi; determines today's date only |
| PG_BIN | installed PostgreSQL binaries, used only by local cluster helper |

Required environment values are validated at startup without echoing secrets. Rental dates are date-only `YYYY-MM-DD`; durations use UTC date arithmetic and are independent of daylight-saving/timezone offsets. Timestamps are UTC ISO strings. All money is **integer whole Pakistani rupees (PKR), not paisa**, with no floating-point calculations. Rates are 1–1,000,000 PKR/day, dates are limited to 365 inclusive days per request/block.

## Layout

```text
src/config/       environment and Sequelize connection
src/models/       Sequelize models and associations
src/routes/       HTTP routes, auth rate limits
src/controllers/  request parsing and response envelopes
src/services/     authentication, ownership and rental rules
src/middleware/   Bearer auth, role checks, error handling
src/validators/   strict Zod payload/query schemas
src/utils/        date arithmetic and API errors
migrations/      schema up/down migrations
seeders/         repeatable development-only demo data
scripts/         local DB, test runner, docs/Postman generator
tests/           real PostgreSQL API and concurrency tests
docs/            endpoint reference, image provenance, verification
postman/         importable v2.1 collection and blank-token environment
```

## Database and migrations

| Table | Relationships and constraints |
|---|---|
| accounts | UUID; unique lowercased trimmed email; customer/vendor role check; bcrypt password hash |
| equipment | UUID; vendor FK to accounts; positive integer rate; optional archive timestamp; vendor/catalog indexes |
| bookings | UUID; customer and vendor FKs; composite FK (equipmentId,vendorId) preserves ownership; JSONB snapshot; dates, six statuses and exact inclusive total constraints |
| availability_blocks | UUID; equipment FK; valid date range; overlap lookup index |
| refresh_sessions | UUID; account FK; hashed opaque token unique; family ID, expiry/revocation timestamps |
| SequelizeMeta | executed migration history |
| SequelizeData | executed seeder history |

All domain tables have createdAt/updatedAt. Foreign keys restrict deletion of equipment/accounts used in rental history; only auth sessions cascade with account deletion. A partial unique index prevents duplicate Pending/Confirmed/Active requests for the same customer, equipment and exact dates. Completed/Cancelled/Rejected records do not prevent a later new request. Models never use `sync()` to manage schema.

```powershell
npm run db:create       # creates missing development/test DBs, preserves existing DBs
npm run migrate
npm run migrate:status
npm run seed
npm run migrate:undo    # destructive schema rollback; only for an intentionally disposable DB
npm run seed:undo       # deletes exact seed IDs only; aborts if non-seed bookings reference them
```

No destructive rollback was performed on the development database. Seed reruns preserve records and dates rather than resetting users' edits; Sequelize tracks the seeder, and deterministic UUIDs prevent duplicates even if invoked again. Seed rollback is transactional and intentionally refuses to orphan non-seed records. Seeding/seed rollback are disabled with NODE_ENV=production.

To inspect in pgAdmin: Register Server → connection host `127.0.0.1`, port `55432`, maintenance database `postgres`, username from local `.env`, password from that same file. Expand Databases → build_rent_db → Schemas → public → Tables. Inspect `SequelizeMeta`, `SequelizeData`, FKs and indexes. The database is created by scripts/migrations, not by manually drawing tables. This task verifies PostgreSQL directly; pgAdmin is an optional management client, not the server.

Useful read-only Query Tool checks:

```sql
SELECT * FROM "SequelizeMeta";
SELECT * FROM "SequelizeData";
SELECT role, count(*) FROM accounts GROUP BY role;
SELECT a.email, count(e.id) AS listings
FROM accounts a JOIN equipment e ON e."vendorId" = a.id GROUP BY a.email;
SELECT tablename FROM pg_tables WHERE schemaname = 'public';
SELECT conname, pg_get_constraintdef(oid) FROM pg_constraint
WHERE connamespace = 'public'::regnamespace;
```

## Authentication and security

Registration accepts only customer/vendor, normalizes emails and hashes passwords with bcrypt cost 12. New passwords require 8–72 characters and at most 72 UTF-8 bytes. The requested shorter legacy demo passwords are seed-only exceptions. Login loads the role from account data. No password hash or token hash appears in API responses.

Register/login return `data.account`, `data.accessToken`, `data.refreshToken`, `data.tokenType` and `data.expiresIn`. Send `Authorization: Bearer <accessToken>`. JWTs contain subject/session identifiers, use HS256 with issuer/audience validation, and expire in 15 minutes by default. Authorization loads the account and session on each request; it never trusts role or identity values from JSON.

Refresh tokens are random 48-byte opaque secrets; the database stores only SHA-256 hashes. POST `/auth/refresh` rotates the token, revokes its old session and returns a new token pair. Reuse of a revoked/expired token revokes its entire family. Refresh/logout serialize on the account row. Use a single refresh operation at a time in Flutter; retrying an old token intentionally revokes the family. Logout revokes the current family immediately, including its access tokens; other device families remain signed in. Requests already authorized and in flight may finish. If the access token has expired, refresh before logout. No password reset or email verification flows are included in this scope.

Helmet headers, a 32 KB JSON limit, strict request schemas, configurable CORS, generic credential errors, IP authentication rate limiting, and sanitized logs are included. Logs contain request ID, method, status and elapsed time, never headers, bodies or query strings. CORS is a browser restriction; it is not authorization. The API does not fetch listing image URLs, avoiding a user-controlled server fetch. For production, terminate HTTPS at a trusted proxy, configure trust-proxy deliberately if needed, and replace the in-memory rate limiter with shared storage when using multiple instances. Expired auth rows are retained; add scheduled retention housekeeping for a long-lived production deployment.

## Rental rules and concurrency

Vendor transitions: Pending → Confirmed or Rejected; Confirmed → Active; Active → Completed. Customer transitions: Pending/Confirmed → Cancelled. Labels match Flutter exactly. Starting/completing checks state, not wall-clock handover time, matching the app's flow.

Pending requests do not reserve dates. Creation rejects unavailable/archived equipment, past start dates, blocked ranges or overlapping Confirmed/Active rentals. Approval rechecks those conditions. Inclusive overlap means one rental ending on a day conflicts with another starting that same day. Availability blocks may not overlap active reservations or other blocks. Setting a listing unavailable does not cancel existing bookings; vendors can still complete them. Archiving rejects pending requests and is blocked until Confirmed/Active rentals are resolved.

Each request, approval, status change, block/unblock, equipment edit and archive locks the equipment row with `SELECT ... FOR UPDATE` in a PostgreSQL transaction. Approval and blocking use the **same lock order: equipment then booking**. Conflicting operations wait for the first transaction to commit, then read current reservations. Database uniqueness and referential/check constraints add protection. This strategy covers multiple API processes sharing PostgreSQL; direct SQL writers must follow the same lock protocol. Automated tests use concurrent HTTP calls against real PostgreSQL. There is no unprotected application check/write pair.

Bookings retain server-calculated price, total, duration, customer email, vendor identity and a complete JSON equipment snapshot. Listing edits never rewrite them. Customer equipment details expose vendor name and UUID only; private vendor email is not public.

## Routes and Flutter integration

See [every endpoint with exact requests/responses and errors](docs/API%20reference.md) and [Integration guide](Integration%20guide.md).

- Health: GET `/health`, GET `/ready`.
- Authentication: POST `/api/v1/auth/register`, `/login`, `/refresh`, `/logout`; GET `/api/v1/auth/me`.
- Catalog: GET `/api/v1/equipment`, `/api/v1/equipment/:id`.
- Customer: POST/GET `/api/v1/customer/bookings`; GET `/:id`; POST `/:id/cancel`.
- Vendor dashboard: GET `/api/v1/vendor/dashboard`.
- Inventory: GET/POST `/api/v1/vendor/equipment`; GET/PATCH `/:id`; POST `/:id/archive`.
- Requests/rentals/history: GET `/api/v1/vendor/bookings`, `/:id`; PATCH `/:id/status`.
- Availability: GET/POST `/api/v1/vendor/equipment/:id/blocks`; DELETE `/:blockId`.

The endpoint reference gives full paths. Booking lists are identity-scoped, paginated and filterable. `view=history` includes all statuses as the Flutter history screen does; `view=rentals` selects Confirmed/Active.

## Demo accounts and images

| Role | Identity | Email | Password | Inventory |
|---|---|---|---|---|
| Vendor | Ali Builders, Karachi | admin@gmail.com | admin123 | 4 |
| Vendor | Hassan Equipment Rentals, Lahore | vendor2@gmail.com | vendor123 | 4 |
| Customer | Shahla Abbasi | user@gmail.com | user123 | none |

The seed adds eight listings, four example bookings (Pending, Confirmed, Active, Completed), and two maintenance blocks. Initial dates are relative to the seeding date; completed history is intentionally in the past. Images are representative rental-category photos, not assertions about the exact make/model or condition of actual inventory. No reviews are invented; `rating` is null.

Image sources, authors and live HTTP/JPEG verification are in [image-verification.json](docs/image-verification.json): excavator by [Robert So](https://www.pexels.com/photo/excavator-at-construction-site-20296265/), mixer by [Rodolfo Gaion](https://www.pexels.com/photo/black-and-white-concrete-mixer-on-construction-site-29735764/), drill by [Antoni Shkraba](https://www.pexels.com/photo/a-man-using-power-tool-4981794/), crane by [Destiny Photography](https://www.pexels.com/photo/crane-on-construction-field-20873551/). These are public JPEG resources under the [Pexels license](https://www.pexels.com/license/). Attribution is included for provenance; do not imply endorsement. Remote availability can change; production should use its own licensed equipment photos and controlled storage.

## Tests, HTTP smoke checks and Postman

```powershell
npm test
npm run docs
npm run postman           # with npm start already running and seed data present
```

`npm test` applies migrations to DB_TEST_NAME only, runs real HTTP API tests through Supertest, and removes only fixtures created by that run. It never truncates a database or touches development demo rows. Tests cover auth, isolation, validation, totals/snapshots, status rules, blocked/overlapping dates, concurrent approvals and approval racing with blocking.

Import [environment.json](postman/environment.json) and [collections.json](postman/collections.json). Select the environment, then run the entire collection in its saved order. The first request generates current relative dates and a unique run ID. Role tokens and created IDs are captured separately. The collection demonstrates the entire rental journey plus intentional 403/404/409 negative tests. It creates fresh listings and registration examples; repeated collection runs add demonstration data. For a clean verification run, use a seeded isolated database. Never export a populated environment with tokens.

The implementation follows the official [Express 5 async error handling](https://expressjs.com/en/5x/guide/error-handling/) and Sequelize [managed transactions](https://sequelize.org/docs/v6/other-topics/transactions/) / [migrations](https://sequelize.org/docs/v6/other-topics/migrations/) APIs. Exact resolved packages are committed in package-lock.json; use `npm ci` to reproduce them. Tooling dependency audit findings and all observed verification outcomes belong in the verification report.

## Scope limits

No deployment or Flutter integration was performed. No automatic SharedPreferences migration, uploads, payment/earnings logic, reviews or out-of-scope modules were added. A block-delete removes an entire interval; single-day toggles can use single-day blocks. Favorites and theme remain Flutter-local. The initial demo seed is reproducible, not an automatic daily refresh of example dates. Public discovery exposes current listing data; historical snapshots are only available to the booking's customer/vendor.
