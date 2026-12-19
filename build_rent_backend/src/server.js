const app = require("./app");
const env = require("./config/env");
const { db } = require("./models");
let server;
async function main() {
  await db.authenticate();
  server = app.listen(env.PORT, env.HOST, () =>
    console.log(`BuildRent API listening on http://${env.HOST}:${env.PORT}`),
  );
  server.on("error", () => {
    console.error("HTTP listener failed");
    process.exitCode = 1;
    db.close();
  });
}
let closing = false;
async function shutdown() {
  if (closing) return;
  closing = true;
  const deadline = setTimeout(() => process.exit(1), 10000).unref();
  if (server) await new Promise((resolve) => server.close(resolve));
  await db.close();
  clearTimeout(deadline);
}
process.on("SIGINT", shutdown);
process.on("SIGTERM", shutdown);
main().catch((e) => {
  console.error(JSON.stringify({ event: "startup_failed", type: e.name }));
  process.exitCode = 1;
});
