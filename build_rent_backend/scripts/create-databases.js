const env = require("../src/config/env");
const { Client } = require("pg");
(async () => {
  const c = new Client({
    host: env.DB_HOST,
    port: env.DB_PORT,
    user: env.DB_USER,
    password: env.DB_PASSWORD,
    database: "postgres",
    ssl: env.DB_SSL === "true" ? { rejectUnauthorized: true } : false,
  });
  try {
    await c.connect();
    for (const name of [env.DB_NAME, env.DB_TEST_NAME]) {
      const r = await c.query("SELECT 1 FROM pg_database WHERE datname=$1", [
        name,
      ]);
      if (!r.rowCount) {
        await c.query(`CREATE DATABASE "${name}"`);
        console.log(`Created ${name}`);
      } else console.log(`Preserved existing ${name}`);
    }
  } finally {
    await c.end();
  }
})().catch((e) => {
  console.error(e.code || e.name);
  process.exitCode = 1;
});
