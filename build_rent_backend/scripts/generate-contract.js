const fs = require("node:fs");
const path = require("node:path");
const root = path.resolve(__dirname, "..");
const write = (name, data) => {
  fs.mkdirSync(path.dirname(path.join(root, name)), { recursive: true });
  fs.writeFileSync(path.join(root, name), data);
};
const json = (v) => JSON.stringify(v, null, 2);
const id = "44444444-4444-4444-8444-000000000001",
  bid = "55555555-5555-4555-8555-000000000001",
  vid = "11111111-1111-4111-8111-111111111111",
  cid = "33333333-3333-4333-8333-333333333333";
const account = {
  id: cid,
  firstName: "Shahla",
  lastName: "Abbasi",
  email: "user@gmail.com",
  role: "customer",
};
const equipment = {
  id,
  vendorId: vid,
  name: "20-ton Tracked Excavator",
  imageUrl:
    "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
  category: "Excavators",
  description: "Hydraulic excavator for foundations and grading.",
  location: "Karachi",
  condition: "Good",
  pricePerDay: 15000,
  rating: null,
  available: true,
  archivedAt: null,
  createdAt: "2026-12-03T00:00:00.000Z",
  updatedAt: "2026-12-03T00:00:00.000Z",
};
const equipmentBody = (({
  name,
  imageUrl,
  category,
  description,
  location,
  condition,
  pricePerDay,
  available,
}) => ({
  name,
  imageUrl,
  category,
  description,
  location,
  condition,
  pricePerDay,
  available,
}))(equipment);
const booking = {
  id: bid,
  customerId: cid,
  customerEmail: account.email,
  vendorId: vid,
  equipmentId: id,
  equipment,
  startDate: "2026-12-10",
  endDate: "2026-12-12",
  status: "Pending",
  pricePerDay: 15000,
  durationDays: 3,
  totalAmount: 45000,
  createdAt: equipment.createdAt,
  updatedAt: equipment.updatedAt,
};
const block = {
  id: "66666666-6666-4666-8666-000000000001",
  equipmentId: id,
  startDate: "2026-12-20",
  endDate: "2026-12-21",
  reason: "Maintenance",
  createdAt: equipment.createdAt,
  updatedAt: equipment.updatedAt,
};
const tokens = {
  account,
  accessToken: "<access-token>",
  refreshToken: "<96-character-hex-refresh-token>",
  tokenType: "Bearer",
  expiresIn: 900,
};
const paged = (data) => ({
  data,
  meta: { page: 1, limit: 20, total: data.length, totalPages: 1 },
});
const pagination =
  "page: integer, default 1, range 1–100000. limit: integer, default 20, range 1–100. Returns data array and meta {page,limit,total,totalPages}; no results gives totalPages=0. Stable ordering by createdAt descending then id ascending unless catalog sort supplied.";
const equipmentFields =
  "Required: name string 1–120; imageUrl HTTPS URL ≤2048; category one of Excavators, Drills, Concrete Mixers, Scaffolding, Welding Machines, Safety Gear, Cranes; description string 1–5000; location string 1–120; condition Excellent/Good/Fair; pricePerDay integer 1–1000000 (whole PKR). Optional: available boolean, default true. All text trimmed except URL. rating is read-only nullable legacy display data. vendorId, id, archivedAt are server-managed.";
const bookingFilters =
  pagination +
  " Optional status: Pending/Confirmed/Rejected/Active/Completed/Cancelled; q string 1–100 searches snapshot name or customer email; view all (default), rentals (Confirmed/Active only), history (all statuses, matching Flutter history screen). status intersects view.";
const endpoints = [];
function endpoint(
  method,
  url,
  name,
  group,
  role,
  body,
  response,
  fields = "",
  query = "",
  code = 200,
) {
  const e = {
    method,
    url,
    name,
    group,
    role,
    body,
    response,
    fields,
    query,
    code,
  };
  endpoints.push(e);
  return e;
}
endpoint("GET", "/health", "Liveness", "Health", null, null, {
  data: { status: "ok" },
});
endpoint("GET", "/ready", "Database readiness", "Health", null, null, {
  data: { status: "ready" },
});
endpoint(
  "POST",
  "/api/v1/auth/register",
  "Register customer or vendor",
  "Authentication",
  null,
  {
    firstName: "New",
    lastName: "Member",
    email: "member@example.com",
    password: "password123",
    role: "customer",
  },
  { data: tokens },
  "Required: firstName/lastName trimmed strings 1–80; email valid normalized address ≤254; password 8–72 characters and ≤72 UTF-8 bytes (not trimmed); role customer or vendor. No other roles or fields accepted. Demo legacy passwords are seed-only exceptions.",
  "",
  201,
);
endpoint(
  "POST",
  "/api/v1/auth/login",
  "Sign in",
  "Authentication",
  null,
  { email: "user@gmail.com", password: "user123" },
  { data: tokens },
  "Required: email valid string ≤254, trimmed and lowercased; password string 1–72. Role is loaded from the database.",
);
endpoint(
  "POST",
  "/api/v1/auth/refresh",
  "Rotate refresh token",
  "Authentication",
  null,
  { refreshToken: "{{customerRefreshToken}}" },
  { data: tokens },
  "Required: refreshToken string, exactly 96 lowercase hexadecimal characters. Bearer token not required.",
);
endpoint(
  "GET",
  "/api/v1/auth/me",
  "Read own account",
  "Authentication",
  "either",
  null,
  { data: account },
);
endpoint(
  "POST",
  "/api/v1/auth/logout",
  "Revoke current session family",
  "Authentication",
  "either",
  null,
  { data: { message: "Logged out" } },
);
endpoint(
  "GET",
  "/api/v1/equipment",
  "Browse equipment",
  "Customer equipment browsing",
  null,
  null,
  paged([equipment]),
  "",
  pagination +
    " Optional q: string 1–100, case-insensitive name/description search; category enum as equipment fields; location exact trimmed string 1–120; minPrice/maxPrice integer 0–1000000, min ≤ max; available true/false; startDate/endDate YYYY-MM-DD supplied together, end ≥ start, filters out blocked/Confirmed/Active dates and unavailable equipment; sort newest (default), priceAsc, priceDesc, name. Archived listings always excluded.",
  "200",
);
endpoint(
  "GET",
  "/api/v1/equipment/:id",
  "Equipment and public vendor details",
  "Customer equipment browsing",
  null,
  null,
  {
    data: {
      ...equipment,
      vendor: { id: vid, firstName: "Ali", lastName: "Builders" },
    },
  },
);
endpoint(
  "POST",
  "/api/v1/customer/bookings",
  "Request rental",
  "Customer bookings",
  "customer",
  {
    equipmentId: "{{equipmentId}}",
    startDate: "{{startDate}}",
    endDate: "{{endDate}}",
  },
  { data: booking },
  "Required: equipmentId UUID; startDate/endDate real YYYY-MM-DD dates, start ≥ today in BUSINESS_TIMEZONE, end ≥ start, inclusive duration ≤365 days. No total, rate, customerId or vendorId accepted.",
  "",
  201,
);
endpoint(
  "GET",
  "/api/v1/customer/bookings",
  "List own bookings",
  "Customer bookings",
  "customer",
  null,
  paged([booking]),
  "",
  bookingFilters,
);
endpoint(
  "GET",
  "/api/v1/customer/bookings/:id",
  "Read own booking",
  "Customer bookings",
  "customer",
  null,
  { data: booking },
);
endpoint(
  "POST",
  "/api/v1/customer/bookings/:id/cancel",
  "Cancel own pending or confirmed booking",
  "Customer bookings",
  "customer",
  null,
  { data: { ...booking, status: "Cancelled" } },
);
endpoint(
  "GET",
  "/api/v1/vendor/dashboard",
  "Vendor dashboard",
  "Vendor dashboard",
  "vendor",
  null,
  {
    data: {
      equipmentCount: 4,
      pendingRequests: 1,
      activeRentals: 0,
      bookingsByStatus: {
        Pending: 1,
        Confirmed: 1,
        Rejected: 0,
        Active: 0,
        Completed: 0,
        Cancelled: 0,
      },
      recentRequests: [booking],
    },
  },
);
endpoint(
  "GET",
  "/api/v1/vendor/equipment",
  "List own inventory",
  "Vendor equipment",
  "vendor",
  null,
  paged([equipment]),
  "",
  pagination +
    " Optional archived: true/false, default false. true selects only archived listings; false selects only non-archived listings.",
);
endpoint(
  "POST",
  "/api/v1/vendor/equipment",
  "Add equipment",
  "Vendor equipment",
  "vendor",
  equipmentBody,
  { data: equipment },
  equipmentFields,
  "",
  201,
);
endpoint(
  "GET",
  "/api/v1/vendor/equipment/:id",
  "Read own listing including archived",
  "Vendor equipment",
  "vendor",
  null,
  { data: equipment },
);
endpoint(
  "PATCH",
  "/api/v1/vendor/equipment/:id",
  "Edit listing or toggle availability",
  "Vendor equipment",
  "vendor",
  { pricePerDay: 16000, available: true },
  { data: { ...equipment, pricePerDay: 16000 } },
  "At least one field required. All fields from Add equipment are optional here with identical types and limits. Unknown fields rejected. " +
    equipmentFields,
);
endpoint(
  "POST",
  "/api/v1/vendor/equipment/:id/archive",
  "Archive retired listing",
  "Vendor equipment",
  "vendor",
  null,
  { data: { ...equipment, available: false, archivedAt: equipment.createdAt } },
  "No body. Returns 409 while Confirmed/Active rentals remain. Pending requests become Rejected. Historical snapshots remain unchanged. Repeated archive is idempotent.",
);
endpoint(
  "GET",
  "/api/v1/vendor/bookings",
  "Vendor requests, rentals and history",
  "Vendor requests/rentals",
  "vendor",
  null,
  paged([booking]),
  "",
  bookingFilters,
);
endpoint(
  "GET",
  "/api/v1/vendor/bookings/:id",
  "Read vendor booking",
  "Vendor requests/rentals",
  "vendor",
  null,
  { data: booking },
);
endpoint(
  "PATCH",
  "/api/v1/vendor/bookings/:id/status",
  "Approve, reject, start or complete",
  "Vendor requests/rentals",
  "vendor",
  { status: "Confirmed" },
  { data: { ...booking, status: "Confirmed" } },
  "Required: status exactly Confirmed, Rejected, Active or Completed. Valid transitions: Pending→Confirmed/Rejected; Confirmed→Active; Active→Completed. Approval rechecks availability and start date. Other transitions return 409. No calendar gating on handover/return beyond state transitions, matching Flutter.",
);
endpoint(
  "GET",
  "/api/v1/vendor/equipment/:id/blocks",
  "List availability blocks",
  "Vendor availability",
  "vendor",
  null,
  paged([block]),
  "",
  pagination +
    " Optional startDate/endDate: YYYY-MM-DD, supplied together, end ≥ start; returns blocks overlapping that range. Use vendor bookings with view=rentals for Booked calendar dates.",
);
endpoint(
  "POST",
  "/api/v1/vendor/equipment/:id/blocks",
  "Block date range",
  "Vendor availability",
  "vendor",
  {
    startDate: "{{blockStartDate}}",
    endDate: "{{blockEndDate}}",
    reason: "Maintenance",
  },
  { data: block },
  "Required: startDate/endDate YYYY-MM-DD, start ≥ today, end ≥ start, ≤365 inclusive days. Optional reason string ≤300, default empty. Overlapping blocks or Confirmed/Active bookings return 409.",
  "",
  201,
);
endpoint(
  "DELETE",
  "/api/v1/vendor/equipment/:id/blocks/:blockId",
  "Remove entire availability block",
  "Vendor availability",
  "vendor",
  null,
  { data: { message: "Availability block removed" } },
  "No body. Deletes the whole block; to unblock one day within a range, remove the block then create the remaining ranges. Each new block is revalidated.",
);

// Generate explicit per-endpoint reference from the same inventory used for Postman.
let reference =
  "# API endpoint reference\n\nGenerated by `npm run docs`. Base URL: http://localhost:3000. JSON responses use data; errors use error. Examples are illustrative; use current dates in requests. Unknown JSON fields and query keys are rejected on validated payloads. Endpoints without a body ignore body content; they never use client identity fields. Public browsing is allowed without authentication. All protected resource lookups return 404 for another owner to avoid exposing record existence.\n\n";
for (const e of endpoints) {
  const params = e.url.includes(":")
    ? "id: UUID of " +
      (e.url.includes("/bookings/") ? "booking" : "equipment") +
      (e.url.includes(":blockId")
        ? "; blockId: UUID of block belonging to that equipment."
        : ".")
    : "None.";
  const example = e.url
    .replace(":blockId", block.id)
    .replace(":id", e.url.includes("/bookings/") ? bid : id);
  reference += `## ${e.method} ${e.url}\n\n${e.name}.\n\n- Example URL: http://localhost:3000${example}\n- Allowed roles: ${e.role === "either" ? "customer or vendor" : e.role || "public (any role or anonymous)"}. Authentication: ${e.role ? "required" : "not required"}.\n- Authorization: ${e.role ? "`Authorization: Bearer <accessToken>`" : "none; do not send a refresh token as Bearer"}.\n- Headers: Accept: application/json${e.body ? "; Content-Type: application/json" : ""}.\n- Path parameters: ${params}\n- Query parameters: ${e.query || "None; no pagination."}\n- Body fields: ${e.fields || "None."}\n\nRequest body${e.body ? "" : " (not sent)"}:\n\n\`\`\`json\n${json(e.body || {})}\n\`\`\`\n\nSuccess: HTTP ${e.code}.\n\n\`\`\`json\n${json(e.response)}\n\`\`\`\n\nErrors for this endpoint:\n\n`;
  const errors = [];
  if (e.body || e.query || e.url.includes(":"))
    errors.push([
      422,
      {
        code: "VALIDATION_ERROR",
        message: "Invalid request",
        details: [
          {
            field: e.body ? "body field" : e.query ? "query field" : "id",
            message: "Invalid value",
          },
        ],
      },
    ]);
  if (e.role)
    errors.push([
      401,
      { code: "UNAUTHENTICATED", message: "Invalid or expired access token" },
    ]);
  if (e.role && e.role !== "either")
    errors.push([
      403,
      { code: "FORBIDDEN", message: `${e.role} role required` },
    ]);
  if (e.url.includes(":"))
    errors.push([404, { code: "NOT_FOUND", message: "Resource not found" }]);
  if (
    e.method !== "GET" &&
    (e.url.includes("bookings") ||
      e.url.includes("blocks") ||
      e.url.includes("archive"))
  )
    errors.push([
      409,
      {
        code: "DATE_CONFLICT",
        message: "Selected dates overlap a rental or availability block",
      },
    ]);
  if (e.url.endsWith("/register"))
    errors.push([
      409,
      {
        code: "DUPLICATE",
        message:
          "An account or active booking with these details already exists",
      },
    ]);
  if (e.url.endsWith("/login"))
    errors.push([
      401,
      {
        code: "INVALID_CREDENTIALS",
        message: "Email or password is incorrect",
      },
    ]);
  if (e.url.endsWith("/refresh"))
    errors.push([
      401,
      {
        code: "INVALID_REFRESH",
        message: "Refresh token expired, revoked or reused",
      },
    ]);
  if (e.url === "/ready")
    errors.push([503, { code: "NOT_READY", message: "Database unavailable" }]);
  if (!errors.length)
    reference +=
      "No request fields or authorization to validate. Unexpected failures use the shared 500 envelope.\n\n";
  for (const [code, error] of errors)
    reference += `HTTP ${code}:\n\n\`\`\`json\n${json({ error: { ...error, requestId: "<request-id>" } })}\n\`\`\`\n\n`;
  reference +=
    "All routes may return 403 CORS_DENIED for an unapproved browser origin, 413 for bodies over 32 KB, or 500 INTERNAL_ERROR. Authentication mutations are limited to 100 requests per IP per 15 minutes (429 RATE_LIMITED). Malformed JSON returns 400 INVALID_JSON.\n\n";
}
write("docs/API reference.md", reference);
const integrationPath = path.join(root, "Integration guide.md");
if (fs.existsSync(integrationPath)) {
  const marker = "<!-- GENERATED ENDPOINT CONTRACT -->";
  const prose = fs.readFileSync(integrationPath, "utf8").split(marker)[0].trimEnd();
  write("Integration guide.md", prose + "\n\n" + marker + "\n\n" + reference.replace(/^## /gm, "### ").replace(/^# API endpoint reference/, "## Complete endpoint contract"));
}
write("docs/endpoints.json", json(endpoints) + "\n");

const folders = [];
const group = (name) => {
  let f = folders.find((x) => x.name === name);
  if (!f) {
    f = { name, item: [] };
    folders.push(f);
  }
  return f;
};
function add(
  e,
  {
    name = e.name,
    folder = e.group,
    actor = e.role === "vendor" ? "vendor1" : "customer",
    body = e.body,
    url = e.url,
    expect = Number(e.code),
    capture = "",
    extra = "",
    query = [],
  } = {},
) {
  const rawPath = url
    .replace(":blockId", "{{availabilityBlockId}}")
    .replace(
      ":id",
      url.includes("/bookings/") ? "{{bookingId}}" : "{{equipmentId}}",
    );
  const headers = [{ key: "Accept", value: "application/json" }];
  if (body) headers.push({ key: "Content-Type", value: "application/json" });
  if (e.role)
    headers.push({
      key: "Authorization",
      value: `Bearer {{${actor}AccessToken}}`,
    });
  const queryString = query
    .filter((q) => !q.disabled)
    .map((q) => q.key + "=" + q.value)
    .join("&");
  const item = {
    name,
    request: {
      method: e.method,
      header: headers,
      url: {
        raw: "{{baseUrl}}" + rawPath + (queryString ? "?" + queryString : ""),
        host: ["{{baseUrl}}"],
        path: rawPath.split("/").filter(Boolean),
        query,
      },
      description: `${e.name}. ${e.fields} ${e.query} Expected HTTP ${expect}. See docs/API reference.md.`,
      ...(body
        ? {
            body: {
              mode: "raw",
              raw: json(body),
              options: { raw: { language: "json" } },
            },
          }
        : {}),
    },
    event: [
      {
        listen: "test",
        script: {
          type: "text/javascript",
          exec: [
            `pm.test('Expected HTTP ${expect}',()=>pm.response.to.have.status(${expect}));`,
            `pm.test('JSON envelope',()=>pm.expect(pm.response.json()).to.have.property(${expect >= 400 ? "'error'" : "'data'"}));`,
            ...(capture
              ? [
                  `if(pm.response.code<300){const d=pm.response.json().data; ${capture}}`,
                ]
              : []),
            extra,
          ].filter(Boolean),
        },
      },
    ],
    response: [],
  };
  group(folder).item.push(item);
  return item;
}
const find = (method, url) =>
  endpoints.find((e) => e.method === method && e.url === url);
const captureTokens = (actor) =>
  `pm.environment.set('${actor}AccessToken',d.accessToken); pm.environment.set('${actor}RefreshToken',d.refreshToken);`;
add(endpoints[0]);
add(endpoints[1]);
for (const [actor, email, password] of [
  ["vendor1", "admin@gmail.com", "admin123"],
  ["vendor2", "vendor2@gmail.com", "vendor123"],
  ["customer", "user@gmail.com", "user123"],
]) {
  add(find("POST", "/api/v1/auth/login"), {
    name: `Login ${actor}`,
    body: { email, password },
    capture: captureTokens(actor),
  });
  add(find("POST", "/api/v1/auth/refresh"), {
    name: `Rotate ${actor} token`,
    body: { refreshToken: `{{${actor}RefreshToken}}` },
    capture: captureTokens(actor),
  });
}
for (const [actor, role] of [
  ["customer2", "customer"],
  ["newVendor", "vendor"],
])
  add(find("POST", "/api/v1/auth/register"), {
    name: `Register ${role}`,
    body: {
      firstName: "Postman",
      lastName: "Demo",
      email: `${actor}.{{runId}}@example.com`,
      password: "postmanPassword123",
      role,
    },
    capture: captureTokens(actor),
  });
add(find("GET", "/api/v1/auth/me"));
add(find("POST", "/api/v1/vendor/equipment"), {
  capture: "pm.environment.set('equipmentId',d.id);",
});
add(find("GET", "/api/v1/vendor/equipment"), {
  query: [
    { key: "page", value: "1" },
    { key: "limit", value: "20" },
    { key: "archived", value: "false" },
  ],
});
add(find("GET", "/api/v1/vendor/equipment/:id"));
add(find("PATCH", "/api/v1/vendor/equipment/:id"));
add(find("POST", "/api/v1/vendor/equipment"), {
  name: "Create separate retirement example",
  capture: "pm.environment.set('archiveEquipmentId',d.id);",
});
add(find("POST", "/api/v1/vendor/equipment/:id/archive"), {
  url: "/api/v1/vendor/equipment/{{archiveEquipmentId}}/archive",
});
add(find("GET", "/api/v1/equipment"), {
  query: [
    { key: "page", value: "1" },
    { key: "limit", value: "20" },
    { key: "sort", value: "priceAsc" },
    { key: "category", value: "Excavators" },
    { key: "location", value: "Karachi" },
    { key: "minPrice", value: "1" },
    { key: "maxPrice", value: "1000000" },
    { key: "available", value: "true" },
    { key: "startDate", value: "{{startDate}}" },
    { key: "endDate", value: "{{endDate}}" },
    { key: "q", value: "Excavator", disabled: true },
  ],
});
add(find("GET", "/api/v1/equipment/:id"));
add(find("POST", "/api/v1/customer/bookings"), {
  capture: "pm.environment.set('bookingId',d.id);",
});
add(find("GET", "/api/v1/customer/bookings"), {
  query: [
    { key: "page", value: "1" },
    { key: "limit", value: "20" },
    { key: "status", value: "Pending" },
    { key: "view", value: "all" },
    { key: "q", value: "Excavator", disabled: true },
  ],
});
add(find("GET", "/api/v1/customer/bookings/:id"));
add(find("POST", "/api/v1/customer/bookings"), {
  name: "Request separate cancellable booking",
  body: {
    equipmentId: "{{equipmentId}}",
    startDate: "{{cancelDate}}",
    endDate: "{{cancelDate}}",
  },
  capture: "pm.environment.set('cancelBookingId',d.id);",
});
add(find("POST", "/api/v1/customer/bookings/:id/cancel"), {
  url: "/api/v1/customer/bookings/{{cancelBookingId}}/cancel",
});
add(find("GET", "/api/v1/vendor/dashboard"));
add(find("GET", "/api/v1/vendor/bookings"), {
  query: [
    { key: "page", value: "1" },
    { key: "limit", value: "20" },
    { key: "view", value: "all" },
    { key: "status", value: "Pending", disabled: true },
    { key: "q", value: "Excavator", disabled: true },
  ],
});
add(find("GET", "/api/v1/vendor/bookings/:id"));
for (const status of ["Confirmed", "Active", "Completed"])
  add(find("PATCH", "/api/v1/vendor/bookings/:id/status"), {
    name: `Set ${status}`,
    body: { status },
  });
add(find("GET", "/api/v1/customer/bookings/:id"), {
  folder: "Vendor requests/rentals",
  name: "Customer sees Completed",
  extra:
    "pm.test('Completed visible to customer',()=>pm.expect(pm.response.json().data.status).to.eql('Completed'));",
});
add(find("POST", "/api/v1/vendor/equipment/:id/blocks"), {
  capture: "pm.environment.set('availabilityBlockId',d.id);",
});
add(find("GET", "/api/v1/vendor/equipment/:id/blocks"), {
  query: [
    { key: "page", value: "1" },
    { key: "limit", value: "20" },
    { key: "startDate", value: "{{blockStartDate}}" },
    { key: "endDate", value: "{{blockEndDate}}" },
  ],
});
add(find("DELETE", "/api/v1/vendor/equipment/:id/blocks/:blockId"));
const negative = "Authorization and conflict examples";
add(find("PATCH", "/api/v1/vendor/equipment/:id"), {
  folder: negative,
  name: "Customer cannot edit equipment",
  actor: "customer",
  expect: 403,
});
add(find("PATCH", "/api/v1/vendor/equipment/:id"), {
  folder: negative,
  name: "Vendor 2 cannot edit Vendor 1 equipment",
  actor: "vendor2",
  expect: 404,
});
add(find("GET", "/api/v1/customer/bookings/:id"), {
  folder: negative,
  name: "Other customer cannot read booking",
  actor: "customer2",
  expect: 404,
});
for (const actor of ["customer", "customer2"])
  add(find("POST", "/api/v1/customer/bookings"), {
    folder: negative,
    name: `Conflicting pending request by ${actor}`,
    actor,
    body: {
      equipmentId: "{{equipmentId}}",
      startDate: "{{conflictStartDate}}",
      endDate: "{{conflictEndDate}}",
    },
    capture: `pm.environment.set('${actor === "customer" ? "conflictA" : "conflictB"}',d.id);`,
  });
add(find("PATCH", "/api/v1/vendor/bookings/:id/status"), {
  folder: negative,
  name: "Vendor 2 cannot approve Vendor 1 booking",
  actor: "vendor2",
  url: "/api/v1/vendor/bookings/{{conflictA}}/status",
  expect: 404,
});
add(find("PATCH", "/api/v1/vendor/bookings/:id/status"), {
  folder: negative,
  name: "Approve first request",
  url: "/api/v1/vendor/bookings/{{conflictA}}/status",
});
add(find("PATCH", "/api/v1/vendor/bookings/:id/status"), {
  folder: negative,
  name: "Conflicting approval rejected",
  url: "/api/v1/vendor/bookings/{{conflictB}}/status",
  expect: 409,
});
add(find("PATCH", "/api/v1/vendor/bookings/:id/status"), {
  folder: negative,
  name: "Reject second pending request",
  url: "/api/v1/vendor/bookings/{{conflictB}}/status",
  body: { status: "Rejected" },
});
add(find("POST", "/api/v1/customer/bookings/:id/cancel"), {
  folder: negative,
  name: "Cancel confirmed test booking",
  url: "/api/v1/customer/bookings/{{conflictA}}/cancel",
});
add(find("POST", "/api/v1/auth/logout"), {
  folder: "Authentication - logout",
  capture:
    "pm.environment.set('customerAccessToken',''); pm.environment.set('customerRefreshToken','');",
});
const collection = {
  info: {
    name: "BuildRent API - complete journey",
    description:
      "Run entire collection in order against seeded development API. Uses fresh listings, unique registration emails, and dates relative to run time. Repeated runs intentionally add demonstration accounts/listings; use the isolated test suite for automatic cleanup. No demo seed records are edited. Negative tests expect 403/404/409. Do not export populated tokens.",
    schema:
      "https://schema.getpostman.com/json/collection/v2.1.0/collection.json",
  },
  event: [
    {
      listen: "prerequest",
      script: {
        type: "text/javascript",
        exec: [
          "if(pm.info.requestName === 'Liveness'){ pm.environment.set('runId',Date.now().toString()); const date=n=>new Date(Date.now()+n*86400000).toISOString().slice(0,10); for(const [k,n] of Object.entries({startDate:5,endDate:7,cancelDate:10,blockStartDate:12,blockEndDate:14,conflictStartDate:20,conflictEndDate:22}))pm.environment.set(k,date(n)); }",
        ],
      },
    },
  ],
  item: folders,
};
write("postman/collections.json", json(collection) + "\n");
const values = [
  {
    key: "baseUrl",
    value: "http://localhost:3000",
    enabled: true,
    type: "default",
  },
];
for (const actor of [
  "customer",
  "vendor1",
  "vendor2",
  "customer2",
  "newVendor",
])
  for (const kind of ["AccessToken", "RefreshToken"])
    values.push({
      key: actor + kind,
      value: "",
      enabled: true,
      type: "secret",
    });
for (const key of [
  "equipmentId",
  "bookingId",
  "availabilityBlockId",
  "archiveEquipmentId",
  "cancelBookingId",
  "conflictA",
  "conflictB",
  "startDate",
  "endDate",
  "cancelDate",
  "blockStartDate",
  "blockEndDate",
  "conflictStartDate",
  "conflictEndDate",
  "runId",
])
  values.push({ key, value: "", enabled: true, type: "default" });
write(
  "postman/environment.json",
  json({
    name: "BuildRent local",
    values,
    _postman_variable_scope: "environment",
  }) + "\n",
);
console.log(
  `Generated ${endpoints.length} documented endpoints and ${folders.reduce((n, f) => n + f.item.length, 0)} Postman requests`,
);
