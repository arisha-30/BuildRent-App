const { test, before, after } = require("node:test");
const assert = require("node:assert/strict");
const { randomUUID } = require("node:crypto");
const request = require("supertest");
const env = require("../src/config/env");
if (env.NODE_ENV !== "test" || env.DB_NAME === env.DB_TEST_NAME)
  throw Error("Refusing to run outside isolated test database");
const app = require("../src/app");
const {
  db,
  Account,
  Equipment,
  Booking,
  Block,
  Session,
} = require("../src/models");
const { Op } = require("sequelize");
const { offset } = require("../src/utils/dates");
const api = request(app);
const run = randomUUID();
const createdAccounts = [];
let customer, otherCustomer, vendor, vendor2;
const fixture = {
  name: "Test excavator",
  imageUrl:
    "https://images.pexels.com/photos/20296265/pexels-photo-20296265.jpeg",
  category: "Excavators",
  description: "Earthworks excavator",
  location: "Karachi",
  condition: "Good",
  pricePerDay: 15000,
  available: true,
};
function call(method, path, who, body) {
  let r = api[method]("/api/v1" + path);
  if (who) r = r.set("Authorization", "Bearer " + who.accessToken);
  if (body !== undefined) r = r.send(body);
  return r;
}
async function register(role, name) {
  const response = await call("post", "/auth/register", null, {
    firstName: name,
    lastName: "Test",
    email: `${name}.${run}@example.com`,
    password: "safePassword123",
    role,
  });
  assert.equal(response.status, 201, JSON.stringify(response.body));
  createdAccounts.push(response.body.data.account.id);
  return response.body.data;
}
async function listing(who = vendor, overrides = {}) {
  const r = await call("post", "/vendor/equipment", who, {
    ...fixture,
    ...overrides,
  });
  assert.equal(r.status, 201, JSON.stringify(r.body));
  return r.body.data;
}
async function book(e, who = customer, start = 5, end = 7) {
  const r = await call("post", "/customer/bookings", who, {
    equipmentId: e.id,
    startDate: offset(start),
    endDate: offset(end),
  });
  assert.equal(r.status, 201, JSON.stringify(r.body));
  return r.body.data;
}
const status = (b, s, who = vendor) =>
  call("patch", `/vendor/bookings/${b.id}/status`, who, { status: s });
before(async () => {
  await db.authenticate();
  vendor = await register("vendor", "vendor");
  vendor2 = await register("vendor", "vendor2");
  customer = await register("customer", "customer");
  otherCustomer = await register("customer", "customer2");
});
after(async () => {
  try {
    await db.transaction(async (transaction) => {
      const equipment = await Equipment.findAll({
        where: { vendorId: { [Op.in]: createdAccounts } },
        attributes: ["id"],
        transaction,
      });
      const ids = equipment.map((e) => e.id);
      await Block.destroy({
        where: { equipmentId: { [Op.in]: ids } },
        transaction,
      });
      await Booking.destroy({
        where: { customerId: { [Op.in]: createdAccounts } },
        transaction,
      });
      await Equipment.destroy({ where: { id: { [Op.in]: ids } }, transaction });
      await Session.destroy({
        where: { accountId: { [Op.in]: createdAccounts } },
        transaction,
      });
      await Account.destroy({
        where: { id: { [Op.in]: createdAccounts } },
        transaction,
      });
    });
  } finally {
    await db.close();
  }
});
test("registration roles, normalized unique email, password validation and no secrets", async () => {
  for (const [a, role] of [
    [customer, "customer"],
    [vendor, "vendor"],
  ]) {
    assert.equal(a.account.role, role);
    assert.equal(a.account.passwordHash, undefined);
    assert.match(a.account.id, /^[a-f0-9-]{36}$/);
  }
  assert.equal(
    (
      await call("post", "/auth/register", null, {
        firstName: "A",
        lastName: "B",
        email: ` ${customer.account.email.toUpperCase()} `,
        password: "longPassword",
        role: "vendor",
      })
    ).status,
    409,
  );
  for (const body of [
    { role: "admin", password: "longPassword" },
    { role: "customer", password: "short" },
    { role: "customer", password: "é".repeat(40) },
  ])
    assert.equal(
      (
        await call("post", "/auth/register", null, {
          firstName: "A",
          lastName: "B",
          email: "invalid-test@example.com",
          ...body,
        })
      ).status,
      422,
    );
});
test("credentials, Bearer authentication, stored role and forged client identity", async () => {
  assert.equal(
    (
      await call("post", "/auth/login", null, {
        email: customer.account.email,
        password: "wrong",
      })
    ).status,
    401,
  );
  const r = await call("post", "/auth/login", null, {
    email: ` ${customer.account.email.toUpperCase()} `,
    password: "safePassword123",
  });
  assert.equal(r.status, 200);
  assert.equal(r.body.data.account.role, "customer");
  assert.equal(
    (
      await call("post", "/auth/login", null, {
        email: customer.account.email,
        password: "safePassword123",
        role: "vendor",
      })
    ).status,
    422,
  );
  assert.equal((await call("get", "/auth/me")).status, 401);
  assert.equal(
    (await call("get", "/auth/me", { accessToken: "forged" })).status,
    401,
  );
  const me = await call("get", "/auth/me", customer);
  assert.equal(me.status, 200);
  assert.deepEqual(me.body.data, customer.account);
});
test("refresh rotation, replay revokes family and logout immediately revokes access", async () => {
  const first = (
    await call("post", "/auth/login", null, {
      email: customer.account.email,
      password: "safePassword123",
    })
  ).body.data;
  const rotated = await call("post", "/auth/refresh", null, {
    refreshToken: first.refreshToken,
  });
  assert.equal(rotated.status, 200);
  assert.notEqual(rotated.body.data.refreshToken, first.refreshToken);
  assert.equal((await call("get", "/auth/me", first)).status, 401);
  assert.equal(
    (
      await call("post", "/auth/refresh", null, {
        refreshToken: first.refreshToken,
      })
    ).status,
    401,
  );
  assert.equal((await call("get", "/auth/me", rotated.body.data)).status, 401);
  const current = (
    await call("post", "/auth/login", null, {
      email: customer.account.email,
      password: "safePassword123",
    })
  ).body.data;
  assert.equal((await call("post", "/auth/logout", current)).status, 200);
  assert.equal((await call("get", "/auth/me", current)).status, 401);
  assert.equal(
    (
      await call("post", "/auth/refresh", null, {
        refreshToken: current.refreshToken,
      })
    ).status,
    401,
  );
});
test("expired access and refresh tokens are rejected", async () => {
  const jwt = require("jsonwebtoken");
  const crypto = require("node:crypto");
  const expired = jwt.sign({ sid: randomUUID() }, env.ACCESS_TOKEN_SECRET, {
    subject: customer.account.id,
    expiresIn: -1,
    issuer: "buildrent",
    audience: "buildrent-app",
    algorithm: "HS256",
  });
  assert.equal(
    (await call("get", "/auth/me", { accessToken: expired })).status,
    401,
  );
  const current = (
    await call("post", "/auth/login", null, {
      email: customer.account.email,
      password: "safePassword123",
    })
  ).body.data;
  await Session.update(
    { expiresAt: new Date(Date.now() - 1000) },
    {
      where: {
        tokenHash: crypto
          .createHash("sha256")
          .update(current.refreshToken)
          .digest("hex"),
      },
    },
  );
  assert.equal(
    (
      await call("post", "/auth/refresh", null, {
        refreshToken: current.refreshToken,
      })
    ).status,
    401,
  );
});
test("equipment validation, role and vendor ownership isolation", async () => {
  const e = await listing();
  const e2 = await listing(vendor2);
  assert.equal(
    (await call("post", "/vendor/equipment", customer, fixture)).status,
    403,
  );
  for (const body of [
    { pricePerDay: 0 },
    { pricePerDay: 1.5 },
    { pricePerDay: -1 },
    { imageUrl: "file:///etc/passwd" },
    { category: "Unknown" },
    { vendorId: vendor2.account.id },
  ])
    assert.equal(
      (await call("post", "/vendor/equipment", vendor, { ...fixture, ...body }))
        .status,
      422,
    );
  for (const [method, path, body] of [
    ["patch", `/vendor/equipment/${e.id}`, { name: "Theft" }],
    ["post", `/vendor/equipment/${e.id}/archive`, {}],
    [
      "post",
      `/vendor/equipment/${e.id}/blocks`,
      { startDate: offset(10), endDate: offset(10) },
    ],
  ])
    assert.equal((await call(method, path, vendor2, body)).status, 404);
  assert.equal(
    (
      await call("patch", `/vendor/equipment/${e.id}`, customer, {
        name: "Theft",
      })
    ).status,
    403,
  );
  const inventory = await call("get", "/vendor/equipment", vendor);
  assert.ok(inventory.body.data.every((x) => x.vendorId === vendor.account.id));
  assert.ok(!inventory.body.data.some((x) => x.id === e2.id));
});
test("partial edits preserve manual availability and empty patches are rejected", async () => {
  const e = await listing(vendor, { available: false });
  const changed = await call("patch", `/vendor/equipment/${e.id}`, vendor, { name: "New title" });
  assert.equal(changed.status, 200);
  assert.equal(changed.body.data.available, false);
  assert.equal((await call("patch", `/vendor/equipment/${e.id}`, vendor, {})).status, 422);
});
test("server totals are inclusive; immutable snapshots survive listing edits", async () => {
  const e = await listing();
  const b = await book(e);
  assert.equal(b.durationDays, 3);
  assert.equal(b.totalAmount, 45000);
  assert.equal(
    (
      await call("post", "/customer/bookings", customer, {
        equipmentId: e.id,
        startDate: offset(10),
        endDate: offset(11),
        totalAmount: 1,
      })
    ).status,
    422,
  );
  await call("patch", `/vendor/equipment/${e.id}`, vendor, {
    name: "Changed name",
    pricePerDay: 25000,
  });
  const got = (await call("get", `/customer/bookings/${b.id}`, customer)).body
    .data;
  assert.equal(got.equipment.name, e.name);
  assert.equal(got.pricePerDay, 15000);
  assert.equal(got.totalAmount, 45000);
  assert.equal(got.vendorId, vendor.account.id);
});
test("customer access, vendor request isolation, invalid ranges and duplicate requests", async () => {
  const e = await listing();
  const b = await book(e);
  assert.equal(
    (await call("get", `/customer/bookings/${b.id}`, otherCustomer)).status,
    404,
  );
  assert.equal(
    (await call("post", `/customer/bookings/${b.id}/cancel`, otherCustomer))
      .status,
    404,
  );
  assert.equal((await status(b, "Confirmed", vendor2)).status, 404);
  assert.equal(
    (
      await call("post", "/customer/bookings", vendor, {
        equipmentId: e.id,
        startDate: offset(5),
        endDate: offset(7),
      })
    ).status,
    403,
  );
  for (const dates of [
    [offset(-1), offset(1)],
    [offset(4), offset(3)],
    ["2027-02-30", "2027-03-01"],
    [offset(1), offset(367)],
  ])
    assert.equal(
      (
        await call("post", "/customer/bookings", customer, {
          equipmentId: e.id,
          startDate: dates[0],
          endDate: dates[1],
        })
      ).status,
      422,
    );
  assert.equal(
    (
      await call("post", "/customer/bookings", customer, {
        equipmentId: e.id,
        startDate: b.startDate,
        endDate: b.endDate,
      })
    ).status,
    409,
  );
  for (const [who, path, key] of [
    [customer, "/customer/bookings", "customerId"],
    [vendor, "/vendor/bookings", "vendorId"],
  ]) {
    const r = await call("get", path, who);
    assert.ok(r.body.data.every((x) => x[key] === who.account.id));
  }
  const two = await call("get", "/vendor/bookings", vendor2);
  assert.ok(!two.body.data.some((x) => x.id === b.id));
});
test("status transitions and both customer cancellation paths", async () => {
  const e = await listing();
  const b = await book(e);
  assert.equal((await status(b, "Completed")).status, 409);
  assert.equal((await status(b, "Confirmed")).status, 200);
  assert.equal((await status(b, "Rejected")).status, 409);
  assert.equal((await status(b, "Active")).status, 200);
  assert.equal(
    (await call("post", `/customer/bookings/${b.id}/cancel`, customer)).status,
    409,
  );
  assert.equal((await status(b, "Completed")).status, 200);
  assert.equal((await status(b, "Active")).status, 409);
  for (const confirmed of [false, true]) {
    const x = await book(e, customer, 15, 17);
    if (confirmed) assert.equal((await status(x, "Confirmed")).status, 200);
    assert.equal(
      (await call("post", `/customer/bookings/${x.id}/cancel`, customer))
        .status,
      200,
    );
  }
  const rejected = await book(e, customer, 20, 21);
  assert.equal((await status(rejected, "Rejected")).status, 200);
});
test("blocked dates, removing blocks, unavailable listings and approval recheck", async () => {
  const e = await listing();
  const b = await book(e);
  const block = await call("post", `/vendor/equipment/${e.id}/blocks`, vendor, {
    startDate: offset(5),
    endDate: offset(7),
    reason: "Maintenance",
  });
  assert.equal(block.status, 201);
  assert.equal((await status(b, "Confirmed")).status, 409);
  assert.equal(
    (
      await call("post", "/customer/bookings", otherCustomer, {
        equipmentId: e.id,
        startDate: offset(7),
        endDate: offset(8),
      })
    ).status,
    409,
  );
  assert.equal(
    (
      await call(
        "delete",
        `/vendor/equipment/${e.id}/blocks/${block.body.data.id}`,
        vendor2,
      )
    ).status,
    404,
  );
  assert.equal(
    (
      await call(
        "delete",
        `/vendor/equipment/${e.id}/blocks/${block.body.data.id}`,
        vendor,
      )
    ).status,
    200,
  );
  await call("patch", `/vendor/equipment/${e.id}`, vendor, {
    available: false,
  });
  assert.equal((await status(b, "Confirmed")).status, 409);
  assert.equal(
    (
      await call("post", "/customer/bookings", otherCustomer, {
        equipmentId: e.id,
        startDate: offset(10),
        endDate: offset(10),
      })
    ).status,
    409,
  );
  await call("patch", `/vendor/equipment/${e.id}`, vendor, { available: true });
  assert.equal((await status(b, "Confirmed")).status, 200);
  assert.equal(
    (
      await call("post", `/vendor/equipment/${e.id}/blocks`, vendor, {
        startDate: offset(7),
        endDate: offset(7),
      })
    ).status,
    409,
  );
});
test("concurrent approvals allow exactly one overlapping confirmed rental", async () => {
  const e = await listing();
  const a = await book(e),
    b = await book(e, otherCustomer, 7, 9);
  const results = await Promise.all([
    status(a, "Confirmed"),
    status(b, "Confirmed"),
  ]);
  assert.deepEqual(results.map((r) => r.status).sort(), [200, 409]);
  assert.equal(
    await Booking.count({ where: { equipmentId: e.id, status: "Confirmed" } }),
    1,
  );
});
test("approval racing with availability block commits exactly one operation", async () => {
  for (let i = 0; i < 4; i++) {
    const e = await listing();
    const b = await book(e);
    const ops = [
      () => status(b, "Confirmed"),
      () =>
        call("post", `/vendor/equipment/${e.id}/blocks`, vendor, {
          startDate: offset(5),
          endDate: offset(7),
        }),
    ];
    if (i % 2) ops.reverse();
    const results = await Promise.all(ops.map((f) => f()));
    assert.equal(results.filter((r) => r.status === 409).length, 1);
    assert.equal(
      results.filter((r) => r.status === 200 || r.status === 201).length,
      1,
    );
    const count =
      (await Booking.count({
        where: { equipmentId: e.id, status: "Confirmed" },
      })) + (await Block.count({ where: { equipmentId: e.id } }));
    assert.equal(count, 1);
  }
});
test("concurrent duplicate requests create one pending row", async () => {
  const e = await listing();
  const body = {
    equipmentId: e.id,
    startDate: offset(30),
    endDate: offset(32),
  };
  const results = await Promise.all([
    call("post", "/customer/bookings", customer, body),
    call("post", "/customer/bookings", customer, body),
  ]);
  assert.deepEqual(results.map((r) => r.status).sort(), [201, 409]);
});
test("catalog filtering, pagination, sorting, vendor privacy and rental history", async () => {
  const e = await listing(vendor, { name: "Unique " + run, pricePerDay: 1234 });
  const b = await book(e);
  await status(b, "Confirmed");
  const url =
    "/equipment?q=" +
    encodeURIComponent(run) +
    "&location=Karachi&category=Excavators&minPrice=1000&maxPrice=2000&sort=priceAsc&limit=1";
  const catalog = await call("get", url);
  assert.equal(catalog.status, 200);
  assert.equal(catalog.body.meta.total, 1);
  assert.equal(catalog.body.data[0].id, e.id);
  const available = await call(
    "get",
    url + `&startDate=${offset(5)}&endDate=${offset(7)}`,
  );
  assert.equal(available.body.meta.total, 0);
  const detail = await call("get", `/equipment/${e.id}`);
  assert.equal(detail.body.data.vendor.email, undefined);
  assert.equal(detail.body.data.vendor.passwordHash, undefined);
  assert.equal((await call("get", "/equipment?limit=101")).status, 422);
  assert.equal(
    (await call("get", "/equipment?startDate=" + offset(5))).status,
    422,
  );
  const rentals = await call(
    "get",
    "/vendor/bookings?view=rentals&q=" + encodeURIComponent(run),
    vendor,
  );
  assert.ok(rentals.body.data.some((x) => x.id === b.id));
  const history = await call(
    "get",
    "/vendor/bookings?view=history&status=Confirmed",
    vendor,
  );
  assert.ok(history.body.data.every((x) => x.status === "Confirmed"));
  const dash = await call("get", "/vendor/dashboard", vendor);
  assert.equal(dash.status, 200);
  assert.ok(
    dash.body.data.recentRequests.every(
      (x) => x.vendorId === vendor.account.id,
    ),
  );
});
test("archive retains history, hides catalog, rejects pending, prevents further booking", async () => {
  const e = await listing();
  const pending = await book(e);
  assert.equal(
    (await call("post", `/vendor/equipment/${e.id}/archive`, vendor)).status,
    200,
  );
  assert.equal((await call("get", `/equipment/${e.id}`)).status, 404);
  assert.equal(
    (await call("get", `/customer/bookings/${pending.id}`, customer)).body.data
      .status,
    "Rejected",
  );
  assert.equal(
    (
      await call("post", "/customer/bookings", customer, {
        equipmentId: e.id,
        startDate: offset(20),
        endDate: offset(21),
      })
    ).status,
    409,
  );
  const e2 = await listing(),
    b = await book(e2);
  await status(b, "Confirmed");
  assert.equal(
    (await call("post", `/vendor/equipment/${e2.id}/archive`, vendor)).status,
    409,
  );
  assert.ok(
    (
      await call("get", "/vendor/equipment?archived=true", vendor)
    ).body.data.some((x) => x.id === e.id),
  );
});
test("database constraints reject bypasses, malformed JSON and health checks", async () => {
  await assert.rejects(
    Account.create({
      firstName: "X",
      lastName: "Y",
      email: "UPPER@example.com",
      role: "admin",
      passwordHash: "x",
    }),
  );
  const e = await listing();
  await assert.rejects(
    Equipment.update({ pricePerDay: -1 }, { where: { id: e.id } }),
  );
  assert.equal((await api.get("/health")).status, 200);
  assert.equal((await api.get("/ready")).status, 200);
  assert.equal(
    (
      await api
        .post("/api/v1/auth/login")
        .set("Content-Type", "application/json")
        .send("{")
    ).status,
    400,
  );
  assert.equal((await call("get", "/equipment/not-a-uuid")).status, 422);
});
