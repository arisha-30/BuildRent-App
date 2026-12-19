"use strict";
module.exports = {
  async up(q) {
    await q.sequelize.transaction(async (transaction) => {
      await q.sequelize.query(
        `
CREATE TABLE accounts (
 id uuid PRIMARY KEY, "firstName" varchar(80) NOT NULL, "lastName" varchar(80) NOT NULL,
 email varchar(254) NOT NULL UNIQUE CHECK (email = lower(btrim(email))),
 role varchar(16) NOT NULL CHECK (role IN ('customer','vendor')), "passwordHash" varchar(255) NOT NULL,
 "createdAt" timestamptz NOT NULL, "updatedAt" timestamptz NOT NULL
);
CREATE TABLE equipment (
 id uuid PRIMARY KEY, "vendorId" uuid NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
 name varchar(120) NOT NULL CHECK(length(btrim(name))>0), "imageUrl" varchar(2048) NOT NULL,
 category varchar(80) NOT NULL, description text NOT NULL, location varchar(120) NOT NULL, condition varchar(40) NOT NULL,
 "pricePerDay" integer NOT NULL CHECK ("pricePerDay">0), rating varchar(16), available boolean NOT NULL DEFAULT true,
 "archivedAt" timestamptz, "createdAt" timestamptz NOT NULL, "updatedAt" timestamptz NOT NULL,
 UNIQUE(id,"vendorId")
);
CREATE INDEX equipment_vendor ON equipment("vendorId");
CREATE INDEX equipment_catalog ON equipment(category,location,"pricePerDay") WHERE "archivedAt" IS NULL;
CREATE TABLE bookings (
 id uuid PRIMARY KEY, "customerId" uuid NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
 "customerEmail" varchar(254) NOT NULL, "vendorId" uuid NOT NULL REFERENCES accounts(id) ON DELETE RESTRICT,
 "equipmentId" uuid NOT NULL, equipment jsonb NOT NULL,
 "startDate" date NOT NULL, "endDate" date NOT NULL CHECK ("endDate">="startDate"),
 status varchar(16) NOT NULL CHECK(status IN ('Pending','Confirmed','Rejected','Active','Completed','Cancelled')),
 "pricePerDay" integer NOT NULL CHECK("pricePerDay">0), "durationDays" integer NOT NULL,
 "totalAmount" integer NOT NULL CHECK("totalAmount">0),
 "createdAt" timestamptz NOT NULL, "updatedAt" timestamptz NOT NULL,
 FOREIGN KEY("equipmentId","vendorId") REFERENCES equipment(id,"vendorId") ON DELETE RESTRICT,
 CHECK ("durationDays"="endDate"-"startDate"+1),
 CHECK ("totalAmount"::bigint="pricePerDay"::bigint*"durationDays")
);
CREATE UNIQUE INDEX booking_duplicate ON bookings("customerId","equipmentId","startDate","endDate") WHERE status IN ('Pending','Confirmed','Active');
CREATE INDEX bookings_customer ON bookings("customerId",status,"createdAt");
CREATE INDEX bookings_vendor ON bookings("vendorId",status,"createdAt");
CREATE INDEX bookings_dates ON bookings("equipmentId","startDate","endDate") WHERE status IN ('Confirmed','Active');
CREATE TABLE availability_blocks (
 id uuid PRIMARY KEY, "equipmentId" uuid NOT NULL REFERENCES equipment(id) ON DELETE RESTRICT,
 "startDate" date NOT NULL, "endDate" date NOT NULL CHECK("endDate">="startDate"), reason varchar(300) NOT NULL DEFAULT '',
 "createdAt" timestamptz NOT NULL, "updatedAt" timestamptz NOT NULL
);
CREATE INDEX blocks_dates ON availability_blocks("equipmentId","startDate","endDate");
CREATE TABLE refresh_sessions (
 id uuid PRIMARY KEY, "accountId" uuid NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
 "familyId" uuid NOT NULL, "tokenHash" varchar(64) NOT NULL UNIQUE, "expiresAt" timestamptz NOT NULL, "revokedAt" timestamptz,
 "createdAt" timestamptz NOT NULL, "updatedAt" timestamptz NOT NULL
);
CREATE INDEX sessions_account ON refresh_sessions("accountId");
CREATE INDEX sessions_family ON refresh_sessions("familyId");
`,
        { transaction },
      );
    });
  },
  async down(q) {
    await q.sequelize.transaction(async (transaction) => {
      for (const t of [
        "refresh_sessions",
        "availability_blocks",
        "bookings",
        "equipment",
        "accounts",
      ])
        await q.dropTable(t, { transaction });
    });
  },
};
