// Creates only this project's private cluster; never touches installed service data.
const fs = require("node:fs");
const path = require("node:path");
const crypto = require("node:crypto");
const { spawnSync } = require("node:child_process");
const root = path.resolve(__dirname, "..");
process.chdir(root);
if (!fs.existsSync(".env")) {
  let template = fs
    .readFileSync(".env.example", "utf8")
    .replace(
      "REPLACE_WITH_DATABASE_PASSWORD",
      crypto.randomBytes(32).toString("hex"),
    )
    .replace(
      "REPLACE_WITH_RANDOM_SECRET_AT_LEAST_48_CHARACTERS",
      crypto.randomBytes(48).toString("hex"),
    );
  fs.writeFileSync(".env", template, { mode: 0o600 });
}
require("dotenv").config({ quiet: true });
const bin = process.env.PG_BIN;
if (!bin) throw Error("Set PG_BIN to the PostgreSQL bin directory");
const data = path.join(root, ".local-postgres", "data");
const log = path.join(root, ".local-postgres", "server.log");
fs.mkdirSync(path.dirname(data), { recursive: true });
function run(name, args, allowFailure = false) {
  const r = spawnSync(
    path.join(bin, name + (process.platform === "win32" ? ".exe" : "")),
    args,
    { stdio: "inherit", windowsHide: true },
  );
  if (r.error) throw r.error;
  if (r.status && !allowFailure) process.exit(r.status);
  return r.status;
}
if (process.argv[2] === "stop") {
  run("pg_ctl", ["-D", data, "-m", "fast", "-w", "stop"]);
  process.exit(0);
}
if (!fs.existsSync(path.join(data, "PG_VERSION"))) {
  const pw = path.join(root, ".local-postgres", "init-password");
  fs.writeFileSync(pw, process.env.DB_PASSWORD, { mode: 0o600 });
  try {
    run("initdb", [
      "-D",
      data,
      "-U",
      process.env.DB_USER,
      "--auth=scram-sha-256",
      `--pwfile=${pw}`,
      "--encoding=UTF8",
      "--locale=C",
    ]);
  } finally {
    fs.unlinkSync(pw);
  }
  fs.appendFileSync(
    path.join(data, "postgresql.conf"),
    `\nlisten_addresses = '127.0.0.1'\nport = ${Number(process.env.DB_PORT)}\n`,
  );
}
if (run("pg_ctl", ["-D", data, "status"], true) !== 0)
  run("pg_ctl", ["-D", data, "-l", log, "-w", "start"]);
