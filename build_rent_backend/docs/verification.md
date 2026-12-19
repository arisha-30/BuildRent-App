# Verification report

Verified on 3 December 2026. No deployment, publishing or Flutter edits were performed.

## Database and migrations

- Project-owned PostgreSQL cluster started on 127.0.0.1:55432 with SCRAM authentication. Existing installed service data was not modified.
- Created `build_rent_db` and isolated `build_rent_test_db`.
- Ran Sequelize migration `202612030001-schema.js` successfully against both databases; development migration status is `up`.
- Queried PostgreSQL tables, FKs, check constraints, indexes and migration/seeder history directly. See [database-verification.json](database-verification.json) for the actual server version and definitions.
- Development counts: **3 accounts, exactly 2 vendors, 8 equipment listings, 4 bookings, 2 availability blocks**. Each vendor owns 4 distinct equipment UUIDs.
- Re-running `npm run seed` was a no-op due to SequelizeData history. The seeder also uses deterministic IDs and findOrCreate to preserve existing records.
- Directly re-executing the seeder's up method also succeeded; a subsequent database query confirmed all development counts were unchanged.
- No destructive migration rollback was performed. pgAdmin GUI inspection was not performed; direct PostgreSQL queries verified the schema and data. README contains pgAdmin connection/inspection instructions.

## Automated PostgreSQL tests

Final `npm test`: **16 passed, 0 failed**, no skipped tests. Migrations were applied to the isolated test database. Tests use real PostgreSQL transactions and concurrent HTTP requests, not mocked persistence.

Coverage: customer/vendor registration; normalized duplicates; credential validation; role determined from stored account; Bearer validation; token rotation/replay/logout; expired access/refresh tokens; role and owner restrictions; customer/vendor list isolation; equipment validation; inclusive server totals; immutable booking snapshots; valid/invalid transitions; customer cancellation; blocked and overlapping dates; availability recheck; archive rules; catalog filters/pagination; database constraints; malformed JSON; health/readiness.

Concurrency assertions: exactly one of two overlapping approvals succeeds; an approval racing with an overlapping block commits exactly one operation (four runs with alternating launch order); concurrent identical requests create one Pending booking.

An initial test-only failure (`update` called on a JSON response rather than a model) was corrected before the passing runs. Tests clean up only their generated fixtures. The test database separately retains seeded and Postman workflow examples.

Final validation review found that Zod defaults could re-enable equipment during a partial edit. The PATCH schema now removes the creation default; a regression test verifies availability stays false during a name-only update and empty patches return 422.

## HTTP smoke checks

Started the development server through `node src/server.js` at http://127.0.0.1:3000. Real network requests returned:

| Endpoint | HTTP result |
|---|---|
| GET /health | 200 |
| GET /ready | 200 |
| GET /api/v1/equipment | 200, total=8 |

The smoke/Postman harness also opened an actual TCP HTTP listener against the isolated test database and verified these endpoints there.

## Postman exports

Both JSON exports parsed successfully. Newman executed the complete v2.1 collection: **45 requests, 91 assertions, 0 failures**. All 25 API endpoints are exercised, including separate tokens for each role, refresh rotation, created IDs, relative dates, rental lifecycle, blocks and expected negative responses. See [postman-verification.json](postman-verification.json).

The environment exports contain blank tokens and no database/JWT secrets. The collection ran against the test database so development remains exactly two vendors/eight listings.

## Image resources

All four representative construction-equipment URLs returned HTTP 200 with an image content type and JPEG magic bytes. See [image-verification.json](image-verification.json) for URL, source page, photographer, byte count and timestamp. No images were downloaded into the Flutter repository or fetched from untrusted user input by the API.

## Dependency checks

Tested with Node.js 26.14.0, npm 11.21.3, Express 5.3.0, Sequelize 6.37.8, Sequelize CLI 6.6.5, pg 8.23.1 and Newman 6.2.3. Exact dependency resolution is in package-lock.json.

`npm audit --omit=dev`: **0 vulnerabilities** after compatible overrides for lodash and UUID. Sequelize uses the UUID package's v1/v4 exports, which remain available in the patched CommonJS-compatible version. Additional patched transitive dependencies remove the identified critical development-tooling finding. Tests and Newman both passed after the overrides.

Full `npm audit`: **11 remaining development-only advisories (5 high, 6 moderate; no critical)** in Newman/Postman tooling and Sequelize CLI's formatting dependencies. See [dependency-audit.json](dependency-audit.json) and [runtime-audit.json](runtime-audit.json). Non-breaking `npm audit fix` could not resolve them. npm proposes major/breaking downgrades; these were not applied. These findings are a known tooling limitation, not a clean full-tree audit claim. Run only trusted collections; production installations can omit dev dependencies after migrations are applied by a separate migration job. The required CLI and runner remain usable and tested.

## Flutter unchanged

`git -C ../build_rent_proj status --porcelain` returned empty before and after this task; `git diff --exit-code` passed. All backend files, secrets, cluster data, documentation and Postman exports are confined to the sibling `build_rent_backend` directory. Existing Flutter tests were read to derive behavior; Flutter tests were not rerun because its source was not changed.

## Remaining work

No missing database credentials or implementation blockers remain for local development. Flutter integration is intentionally left to the user. Development-tooling audit findings above remain; no claim of production deployment or a fully clean development dependency audit is made.
