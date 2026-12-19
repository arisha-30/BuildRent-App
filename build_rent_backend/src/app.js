const express = require("express");
const helmet = require("helmet");
const cors = require("cors");
const { randomUUID } = require("node:crypto");
const env = require("./config/env");
const { db } = require("./models");
const { ApiError } = require("./utils/errors");
const app = express();
app.set('trust proxy', 1);
app.disable("x-powered-by");
app.use(helmet());
app.use((req, res, next) => {
  req.requestId = randomUUID();
  res.setHeader("X-Request-Id", req.requestId);
  const start = Date.now();
  res.on("finish", () => {
    if (env.NODE_ENV !== "test")
      console.log(
        JSON.stringify({
          requestId: req.requestId,
          method: req.method,
          status: res.statusCode,
          durationMs: Date.now() - start,
        }),
      );
  });
  next();
});
const origins = env.CORS_ORIGINS.split(",")
  .map((s) => s.trim())
  .filter(Boolean);
app.use(
  cors({
    origin(origin, cb) {
      if (!origin || origins.includes(origin)) cb(null, true);
      else cb(new ApiError(403, "CORS_DENIED", "Origin is not allowed"));
    },
    allowedHeaders: ["Content-Type", "Authorization",'ngrok-skip-browser-warning'],
    methods: ["GET", "POST", "PATCH", "DELETE", "OPTIONS"],
  }),
);
app.use(express.json({ limit: "32kb" }));
app.get("/health", (req, res) => res.json({ data: { status: "ok" } }));
app.get("/ready", async (req, res) => {
  try {
    await db.authenticate();
    res.json({ data: { status: "ready" } });
  } catch {
    res
      .status(503)
      .json({ error: { code: "NOT_READY", message: "Database unavailable" } });
  }
});
app.use("/api/v1", require("./routes"));
app.use((req, res, next) =>
  next(new ApiError(404, "NOT_FOUND", "Route not found")),
);
app.use(require("./middleware/errors"));
module.exports = app;
