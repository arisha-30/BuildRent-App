const { Op, QueryTypes } = require("sequelize");
const { db, Equipment, Booking, Block, Account } = require("../models");
const { found, fail } = require("../utils/errors");
const { days, today } = require("../utils/dates");
const scope = (account) =>
  account.role === "vendor"
    ? { vendorId: account.id }
    : { customerId: account.id };
const pageOptions = (q) => ({
  limit: q.limit,
  offset: (q.page - 1) * q.limit,
  order: [
    ["createdAt", "DESC"],
    ["id", "ASC"],
  ],
});
const page = (rows, count, q) => ({
  data: rows,
  meta: {
    page: q.page,
    limit: q.limit,
    total: count,
    totalPages: Math.ceil(count / q.limit),
  },
});
const overlap = (startDate, endDate) => ({
  startDate: { [Op.lte]: endDate },
  endDate: { [Op.gte]: startDate },
});
function futureRange(start, end) {
  if (start < today())
    fail(422, "VALIDATION_ERROR", "Start date must be today or later");
  if (days(start, end) > 365)
    fail(
      422,
      "VALIDATION_ERROR",
      "Maximum rental or block duration is 365 days",
    );
}
// Every operation that can change availability takes this lock FIRST.
async function lockedEquipment(id, transaction, vendorId) {
  return found(
    await Equipment.findOne({
      where: { id, ...(vendorId ? { vendorId } : {}) },
      transaction,
      lock: transaction.LOCK.UPDATE,
    }),
  );
}
async function checkAvailability(e, startDate, endDate, transaction, exclude) {
  if (!e.available || e.archivedAt)
    fail(409, "UNAVAILABLE", "Equipment is unavailable or archived");
  const occupied = await Booking.count({
    where: {
      equipmentId: e.id,
      status: { [Op.in]: ["Confirmed", "Active"] },
      ...overlap(startDate, endDate),
      ...(exclude ? { id: { [Op.ne]: exclude } } : {}),
    },
    transaction,
  });
  const blocked = await Block.count({
    where: { equipmentId: e.id, ...overlap(startDate, endDate) },
    transaction,
  });
  if (occupied || blocked)
    fail(
      409,
      "DATE_CONFLICT",
      "Selected dates overlap a rental or availability block",
    );
}
async function catalog(q) {
  // Bound replacements avoid SQL interpolation of user-controlled filter values.
  const clauses = ['e."archivedAt" IS NULL'];
  const replacements = { limit: q.limit, offset: (q.page - 1) * q.limit };
  for (const key of ["category", "location", "available"])
    if (q[key] !== undefined) {
      clauses.push(`e."${key}" = :${key}`);
      replacements[key] = q[key];
    }
  if (q.q) {
    clauses.push("(e.name ILIKE :search OR e.description ILIKE :search)");
    replacements.search = "%" + q.q.replace(/[\\%_]/g, "\\$&") + "%";
  }
  if (q.minPrice !== undefined) {
    clauses.push('e."pricePerDay" >= :minPrice');
    replacements.minPrice = q.minPrice;
  }
  if (q.maxPrice !== undefined) {
    clauses.push('e."pricePerDay" <= :maxPrice');
    replacements.maxPrice = q.maxPrice;
  }
  if (q.startDate) {
    clauses.push(
      `e.available = true AND NOT EXISTS (SELECT 1 FROM bookings b WHERE b."equipmentId"=e.id AND b.status IN ('Confirmed','Active') AND b."startDate"<=:endDate AND b."endDate">=:startDate) AND NOT EXISTS (SELECT 1 FROM availability_blocks a WHERE a."equipmentId"=e.id AND a."startDate"<=:endDate AND a."endDate">=:startDate)`,
    );
    replacements.startDate = q.startDate;
    replacements.endDate = q.endDate;
  }
  const order = {
    newest: 'e."createdAt" DESC',
    priceAsc: 'e."pricePerDay" ASC',
    priceDesc: 'e."pricePerDay" DESC',
    name: "e.name ASC",
  }[q.sort];
  const where = clauses.join(" AND ");
  return db.transaction(
    { isolationLevel: "REPEATABLE READ", readOnly: true },
    async (transaction) => {
      const [count] = await db.query(
        `SELECT count(*)::integer AS total FROM equipment e WHERE ${where}`,
        { replacements, type: QueryTypes.SELECT, transaction },
      );
      const rows = await db.query(
        `SELECT e.* FROM equipment e WHERE ${where} ORDER BY ${order},e.id LIMIT :limit OFFSET :offset`,
        { replacements, type: QueryTypes.SELECT, transaction },
      );
      return page(rows, count.total, q);
    },
  );
}
async function detail(id) {
  return found(
    await Equipment.findOne({
      where: { id, archivedAt: null },
      include: [
        {
          model: Account,
          as: "vendor",
          attributes: ["id", "firstName", "lastName"],
        },
      ],
    }),
  );
}
async function inventory(account, q) {
  const r = await Equipment.findAndCountAll({
    where: {
      vendorId: account.id,
      archivedAt: q.archived ? { [Op.ne]: null } : null,
    },
    ...pageOptions(q),
  });
  return page(r.rows, r.count, q);
}
async function vendorDetail(account, id) {
  return found(
    await Equipment.findOne({ where: { id, vendorId: account.id } }),
  );
}
async function createEquipment(account, body) {
  return Equipment.create({ ...body, vendorId: account.id });
}
async function editEquipment(account, id, body) {
  return db.transaction(async (t) => {
    const e = await lockedEquipment(id, t, account.id);
    if (e.archivedAt)
      fail(409, "ARCHIVED", "Archived equipment cannot be edited");
    return e.update(body, { transaction: t });
  });
}
async function archive(account, id) {
  return db.transaction(async (t) => {
    const e = await lockedEquipment(id, t, account.id);
    if (
      await Booking.count({
        where: {
          equipmentId: id,
          status: { [Op.in]: ["Confirmed", "Active"] },
        },
        transaction: t,
      })
    )
      fail(
        409,
        "ACTIVE_RENTALS",
        "Finish or cancel confirmed/active rentals before retiring equipment",
      );
    await e.update(
      { archivedAt: e.archivedAt || new Date(), available: false },
      { transaction: t },
    );
    await Booking.update(
      { status: "Rejected" },
      { where: { equipmentId: id, status: "Pending" }, transaction: t },
    );
    return e;
  });
}
async function request(account, body) {
  futureRange(body.startDate, body.endDate);
  return db.transaction(async (transaction) => {
    const e = await lockedEquipment(body.equipmentId, transaction);
    await checkAvailability(e, body.startDate, body.endDate, transaction);
    const durationDays = days(body.startDate, body.endDate);
    const totalAmount = durationDays * e.pricePerDay;
    if (totalAmount > 2147483647)
      fail(422, "VALIDATION_ERROR", "Rental amount exceeds supported limit");
    return Booking.create(
      {
        ...body,
        customerId: account.id,
        customerEmail: account.email,
        vendorId: e.vendorId,
        equipment: e.toJSON(),
        pricePerDay: e.pricePerDay,
        durationDays,
        totalAmount,
        status: "Pending",
      },
      { transaction },
    );
  });
}
async function bookingDetail(account, id) {
  return found(await Booking.findOne({ where: { id, ...scope(account) } }));
}
async function bookings(account, q) {
  const where = scope(account);
  if (q.status) where.status = q.status;
  if (q.view === "rentals")
    where[Op.and] = [{ status: { [Op.in]: ["Confirmed", "Active"] } }];
  if (q.q) {
    const term = "%" + q.q.replace(/[\\%_]/g, "\\$&") + "%";
    where[Op.or] = [
      { customerEmail: { [Op.iLike]: term } },
      { "equipment.name": { [Op.iLike]: term } },
    ];
  }
  const r = await Booking.findAndCountAll({ where, ...pageOptions(q) });
  return page(r.rows, r.count, q);
}
async function transition(account, id, status) {
  return db.transaction(async (transaction) => {
    const probe = found(
      await Booking.findOne({ where: { id, ...scope(account) }, transaction }),
    );
    const e = await lockedEquipment(probe.equipmentId, transaction);
    const b = await Booking.findByPk(id, {
      transaction,
      lock: transaction.LOCK.UPDATE,
    });
    const transitions =
      account.role === "vendor"
        ? {
            Pending: ["Confirmed", "Rejected"],
            Confirmed: ["Active"],
            Active: ["Completed"],
          }
        : { Pending: ["Cancelled"], Confirmed: ["Cancelled"] };
    if (!(transitions[b.status] || []).includes(status))
      fail(409, "INVALID_TRANSITION", `Cannot change ${b.status} to ${status}`);
    if (status === "Confirmed") {
      futureRange(b.startDate, b.endDate);
      await checkAvailability(e, b.startDate, b.endDate, transaction, b.id);
    }
    return b.update({ status }, { transaction });
  });
}
async function blocks(account, id, q) {
  await vendorDetail(account, id);
  const r = await Block.findAndCountAll({
    where: {
      equipmentId: id,
      ...(q.startDate ? overlap(q.startDate, q.endDate) : {}),
    },
    ...pageOptions(q),
  });
  return page(r.rows, r.count, q);
}
async function addBlock(account, id, body) {
  futureRange(body.startDate, body.endDate);
  return db.transaction(async (transaction) => {
    const e = await lockedEquipment(id, transaction, account.id);
    if (e.archivedAt) fail(409, "ARCHIVED", "Equipment is archived");
    const rentals = await Booking.count({
      where: {
        equipmentId: id,
        status: { [Op.in]: ["Confirmed", "Active"] },
        ...overlap(body.startDate, body.endDate),
      },
      transaction,
    });
    const existing = await Block.count({
      where: { equipmentId: id, ...overlap(body.startDate, body.endDate) },
      transaction,
    });
    if (rentals || existing)
      fail(409, "DATE_CONFLICT", "Dates overlap an existing rental or block");
    return Block.create({ ...body, equipmentId: id }, { transaction });
  });
}
async function removeBlock(account, id, blockId) {
  return db.transaction(async (transaction) => {
    await lockedEquipment(id, transaction, account.id);
    const b = found(
      await Block.findOne({
        where: { id: blockId, equipmentId: id },
        transaction,
      }),
    );
    await b.destroy({ transaction });
    return { message: "Availability block removed" };
  });
}
async function dashboard(account) {
  return db.transaction(
    { isolationLevel: "REPEATABLE READ", readOnly: true },
    async (transaction) => {
      const inventoryCount = await Equipment.count({
        where: { vendorId: account.id, archivedAt: null },
        transaction,
      });
      const counts = await Booking.findAll({
        attributes: ["status", [db.fn("COUNT", db.col("id")), "count"]],
        where: { vendorId: account.id },
        group: ["status"],
        raw: true,
        transaction,
      });
      const byStatus = Object.fromEntries(
        require("../validators").statuses.map((s) => [s, 0]),
      );
      for (const c of counts) byStatus[c.status] = Number(c.count);
      const recentRequests = await Booking.findAll({
        where: { vendorId: account.id, status: "Pending" },
        limit: 5,
        order: [
          ["createdAt", "DESC"],
          ["id", "ASC"],
        ],
        transaction,
      });
      return {
        equipmentCount: inventoryCount,
        pendingRequests: byStatus.Pending,
        activeRentals: byStatus.Active,
        bookingsByStatus: byStatus,
        recentRequests,
      };
    },
  );
}
module.exports = {
  catalog,
  detail,
  inventory,
  vendorDetail,
  createEquipment,
  editEquipment,
  archive,
  request,
  bookingDetail,
  bookings,
  transition,
  blocks,
  addBlock,
  removeBlock,
  dashboard,
};
