const { z } = require("zod");
const text = (n) => z.string().trim().min(1).max(n);
const uuid = z.uuid();
const date = z
  .string()
  .regex(/^\d{4}-\d{2}-\d{2}$/)
  .refine(
    (v) =>
      v.slice(0, 4) !== "0000" &&
      !Number.isNaN(Date.parse(v + "T00:00:00Z")) &&
      new Date(v + "T00:00:00Z").toISOString().slice(0, 10) === v,
    "Invalid calendar date",
  );
const range = { startDate: date, endDate: date };
const rangeCheck = (v) => v.endDate >= v.startDate;
const statuses = [
  "Pending",
  "Confirmed",
  "Rejected",
  "Active",
  "Completed",
  "Cancelled",
];
const categories = [
  "Excavators",
  "Drills",
  "Concrete Mixers",
  "Scaffolding",
  "Welding Machines",
  "Safety Gear",
  "Cranes",
];
const email = z.string().trim().toLowerCase().pipe(z.email().max(254));
const password = z
  .string()
  .min(8)
  .max(72)
  .refine(
    (v) => Buffer.byteLength(v, "utf8") <= 72,
    "Password must be at most 72 UTF-8 bytes",
  );
const login = z.strictObject({ email, password: z.string().min(1).max(72) });
const register = z.strictObject({
  firstName: text(80),
  lastName: text(80),
  email,
  password,
  role: z.enum(["customer", "vendor"]),
});
const refresh = z.strictObject({
  refreshToken: z.string().regex(/^[a-f0-9]{96}$/),
});
const equipment = z.strictObject({
  name: text(120),
  imageUrl: z
    .url()
    .max(2048)
    .refine((v) => new URL(v).protocol === "https:", "Use an HTTPS image URL"),
  category: z.enum(categories),
  description: text(5000),
  location: text(120),
  condition: z.enum(["Excellent", "Good", "Fair"]),
  pricePerDay: z.number().int().positive().max(1000000),
  available: z.boolean().default(true),
});
const equipmentPatch = equipment
  .partial()
  .extend({ available: z.boolean().optional() })
  .refine((v) => Object.keys(v).length > 0, "At least one field required");
const booking = z
  .strictObject({ equipmentId: uuid, ...range })
  .refine(rangeCheck, "End must be on or after start");
const block = z
  .strictObject({ ...range, reason: z.string().trim().max(300).default("") })
  .refine(rangeCheck, "End must be on or after start");
const pagination = {
  page: z.coerce.number().int().min(1).max(100000).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
};
const bool = z.enum(["true", "false"]).transform((v) => v === "true");
const catalog = z
  .strictObject({
    ...pagination,
    q: text(100).optional(),
    category: z.enum(categories).optional(),
    location: text(120).optional(),
    minPrice: z.coerce.number().int().min(0).max(1000000).optional(),
    maxPrice: z.coerce.number().int().min(0).max(1000000).optional(),
    available: bool.optional(),
    startDate: date.optional(),
    endDate: date.optional(),
    sort: z.enum(["newest", "priceAsc", "priceDesc", "name"]).default("newest"),
  })
  .refine(
    (v) =>
      (!v.startDate && !v.endDate) ||
      (v.startDate && v.endDate && rangeCheck(v)),
    "Supply a valid date pair",
  )
  .refine(
    (v) => v.minPrice == null || v.maxPrice == null || v.minPrice <= v.maxPrice,
    "Invalid price range",
  );
const inventory = z.strictObject({
  ...pagination,
  archived: bool.default(false),
});
const bookingQuery = z.strictObject({
  ...pagination,
  status: z.enum(statuses).optional(),
  q: text(100).optional(),
  view: z.enum(["all", "rentals", "history"]).default("all"),
});
const blockQuery = z
  .strictObject({
    ...pagination,
    startDate: date.optional(),
    endDate: date.optional(),
  })
  .refine(
    (v) =>
      (!v.startDate && !v.endDate) ||
      (v.startDate && v.endDate && rangeCheck(v)),
    "Supply a valid date pair",
  );
const transition = z.strictObject({
  status: z.enum(["Confirmed", "Rejected", "Active", "Completed"]),
});
module.exports = {
  uuid,
  date,
  register,
  login,
  refresh,
  equipment,
  equipmentPatch,
  booking,
  block,
  catalog,
  inventory,
  bookingQuery,
  blockQuery,
  transition,
  statuses,
  categories,
};
