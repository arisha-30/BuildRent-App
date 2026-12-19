const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const { db, Account, Equipment, Booking, Block } = require("../src/models");
const { QueryTypes } = require("sequelize");
(async () => {
  try {
    await db.authenticate();
    const migration = await db.query('SELECT * FROM "SequelizeMeta"', {
      type: QueryTypes.SELECT,
    });
    assert.equal(migration.length, 1);
    const seeds = await db.query('SELECT * FROM "SequelizeData"', {
      type: QueryTypes.SELECT,
    });
    assert.equal(seeds.length, 1);
    const before = {
      accounts: await Account.count(),
      vendors: await Account.count({ where: { role: "vendor" } }),
      equipment: await Equipment.count(),
      bookings: await Booking.count(),
      blocks: await Block.count(),
    };
    assert.deepEqual(before, {
      accounts: 3,
      vendors: 2,
      equipment: 8,
      bookings: 4,
      blocks: 2,
    });
    const inventories = await db.query(
      'SELECT a.email, count(e.id)::integer AS listings FROM accounts a JOIN equipment e ON e."vendorId"=a.id GROUP BY a.email ORDER BY a.email',
      { type: QueryTypes.SELECT },
    );
    assert.deepEqual(inventories, [
      { email: "admin@gmail.com", listings: 4 },
      { email: "vendor2@gmail.com", listings: 4 },
    ]);
    const constraints = await db.query(
      "SELECT conname, pg_get_constraintdef(oid) AS definition FROM pg_constraint WHERE connamespace='buildrent'::regnamespace ORDER BY conname",
      { type: QueryTypes.SELECT },
    );
    const indexes = await db.query(
      "SELECT tablename,indexname,indexdef FROM pg_indexes WHERE schemaname='buildrent' ORDER BY tablename,indexname",
      { type: QueryTypes.SELECT },
    );
    const tables = await db.query(
      "SELECT tablename FROM pg_tables WHERE schemaname='buildrent' ORDER BY tablename",
      { type: QueryTypes.SELECT },
    );
    const [version] = await db.query("SELECT version()", {
      type: QueryTypes.SELECT,
    });
    const result = {
      verifiedAt: new Date().toISOString(),
      database: db.config.database,
      version: version.version,
      migrations: migration,
      seeds,
      counts: before,
      inventories,
      tables,
      constraints,
      indexes,
    };
    fs.mkdirSync(path.resolve(__dirname, "../docs"), { recursive: true });
    fs.writeFileSync(
      path.resolve(__dirname, "../docs/database-verification.json"),
      JSON.stringify(result, null, 2) + "\n",
    );
    console.log(
      JSON.stringify({
        database: result.database,
        counts: before,
        inventories,
        migrations: migration,
      }),
    );
  } finally {
    await db.close();
  }
})().catch((e) => {
  console.error(e.message);
  process.exitCode = 1;
});
