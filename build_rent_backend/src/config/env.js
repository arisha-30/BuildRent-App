require("dotenv").config({ quiet: true });
const { z } = require("zod");
const schema = z.object({
  DB_SCHEMA: z.string().regex(/^[a-z][a-z0-9_]*$/).default('public'),
  DATABASE_URL: z.string().url().optional(),
  NODE_ENV: z
    .enum(["development", "test", "production"])
    .default("development"),
  HOST: z.string().default("127.0.0.1"),
  PORT: z.coerce.number().int().min(1).max(65535).default(3000),
  DB_HOST: z.string().min(1),
  DB_PORT: z.coerce.number().int().positive(),
  DB_NAME: z.string().regex(/^[a-z][a-z0-9_]*$/),
  DB_TEST_NAME: z
    .string()
    .regex(/^[a-z][a-z0-9_]*_test[a-z0-9_]*$/)
    .default("build_rent_test_db"),
  DB_USER: z.string().min(1),
  DB_PASSWORD: z.string().min(1),
  DB_SSL: z.enum(["true", "false"]).default("false"),
  ACCESS_TOKEN_SECRET: z.string().min(48),
  ACCESS_TOKEN_SECONDS: z.coerce.number().int().min(60).max(3600).default(900),
  REFRESH_TOKEN_DAYS: z.coerce.number().int().min(1).max(90).default(30),
  CORS_ORIGINS: z.string().default(""),
  BUSINESS_TIMEZONE: z.string().default("Asia/Karachi"),
  PG_BIN: z.string().optional(),
});
const parsed = schema.safeParse(process.env);
if (!parsed.success)
  throw new Error(
    `Invalid environment keys: ${parsed.error.issues.map((i) => i.path.join(".")).join(", ")}`,
  );
const env = parsed.data;
new Intl.DateTimeFormat("en-CA", { timeZone: env.BUSINESS_TIMEZONE }).format();
if (
  env.NODE_ENV === "production" &&
  /REPLACE|CHANGE/.test(env.ACCESS_TOKEN_SECRET + env.DB_PASSWORD)
)
  throw new Error("Replace placeholder secrets");
module.exports = env;
