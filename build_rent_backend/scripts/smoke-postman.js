// Run only on the isolated test database: the collection creates workflow examples.
process.env.NODE_ENV = "test";
const fs = require("node:fs");
const path = require("node:path");
const newman = require("newman");
const env = require("../src/config/env");
if (env.DB_TEST_NAME === env.DB_NAME)
  throw Error("Distinct test database required");
const app = require("../src/app");
const { db } = require("../src/models");
(async () => {
  let server;
  try {
    await db.authenticate();
    server = app.listen(0, "127.0.0.1");
    await new Promise((resolve, reject) => {
      server.once("listening", resolve);
      server.once("error", reject);
    });
    const baseUrl = `http://127.0.0.1:${server.address().port}`;
    const smoke = [];
    for (const route of ["/health", "/ready", "/api/v1/equipment"]) {
      const r = await fetch(baseUrl + route);
      const body = await r.json();
      if (!r.ok || !body.data) throw Error(`Smoke failed: ${route}`);
      smoke.push({ route, status: r.status });
    }
    const collection = JSON.parse(
      fs.readFileSync(path.resolve(__dirname, "../postman/collections.json")),
    );
    const environment = JSON.parse(
      fs.readFileSync(path.resolve(__dirname, "../postman/environment.json")),
    );
    if (environment.values.some((v) => /Token$/.test(v.key) && v.value))
      throw Error("Exported environment contains tokens");
    environment.values.find((v) => v.key === "baseUrl").value = baseUrl;
    const summary = await new Promise((resolve, reject) =>
      newman.run(
        { collection, environment, reporters: [], timeoutRequest: 15000 },
        (err, result) => (err ? reject(err) : resolve(result)),
      ),
    );
    const result = {
      verifiedAt: new Date().toISOString(),
      database: env.DB_TEST_NAME,
      smoke,
      stats: summary.run.stats,
      failures: summary.run.failures.map((f) => ({
        request: f.source?.name,
        test: f.error?.test,
        message: f.error?.message,
      })),
    };
    fs.writeFileSync(
      path.resolve(__dirname, "../docs/postman-verification.json"),
      JSON.stringify(result, null, 2) + "\n",
    );
    console.log(JSON.stringify(result, null, 2));
    if (result.failures.length) process.exitCode = 1;
  } finally {
    if (server) await new Promise((resolve) => server.close(resolve));
    await db.close();
  }
})().catch((e) => {
  console.error(e.message);
  process.exitCode = 1;
});
