const { spawnSync } = require("node:child_process");
const path = require("node:path");
require("dotenv").config({ quiet: true });
const name = process.env.DB_TEST_NAME;
if (!name || !/_test(?:_|$)/.test(name) || name === process.env.DB_NAME)
  throw Error("Tests require a distinct DB_TEST_NAME containing _test");
const env = { ...process.env, NODE_ENV: "test" };
for (const args of [
  [
    require.resolve("sequelize-cli/lib/sequelize"),
    "db:migrate",
    "--env",
    "test",
  ],
  [
    "--test",
    "--test-concurrency=1",
    path.resolve(__dirname, "../tests/api.test.js"),
  ],
]) {
  const r = spawnSync(process.execPath, args, {
    env,
    stdio: "inherit",
    windowsHide: true,
  });
  if (r.status !== 0) process.exit(r.status || 1);
}
