const auth = require("../services/auth");
const rentals = require("../services/rentals");
const v = require("../validators");
const ok = (res, data, status = 200) => res.status(status).json({ data });
const id = (req) => v.uuid.parse(req.params.id);
module.exports = {
  register: async (req, res) =>
    ok(res, await auth.register(v.register.parse(req.body)), 201),
  login: async (req, res) => ok(res, await auth.login(v.login.parse(req.body))),
  refresh: async (req, res) =>
    ok(res, await auth.refresh(v.refresh.parse(req.body).refreshToken)),
  me: async (req, res) => ok(res, auth.publicAccount(req.account)),
  logout: async (req, res) =>
    ok(res, await auth.logout(req.account, req.session)),
  catalog: async (req, res) =>
    res.json(await rentals.catalog(v.catalog.parse(req.query))),
  detail: async (req, res) => ok(res, await rentals.detail(id(req))),
  inventory: async (req, res) =>
    res.json(
      await rentals.inventory(req.account, v.inventory.parse(req.query)),
    ),
  vendorDetail: async (req, res) =>
    ok(res, await rentals.vendorDetail(req.account, id(req))),
  createEquipment: async (req, res) =>
    ok(
      res,
      await rentals.createEquipment(req.account, v.equipment.parse(req.body)),
      201,
    ),
  editEquipment: async (req, res) =>
    ok(
      res,
      await rentals.editEquipment(
        req.account,
        id(req),
        v.equipmentPatch.parse(req.body),
      ),
    ),
  archive: async (req, res) =>
    ok(res, await rentals.archive(req.account, id(req))),
  request: async (req, res) =>
    ok(res, await rentals.request(req.account, v.booking.parse(req.body)), 201),
  bookings: async (req, res) =>
    res.json(
      await rentals.bookings(req.account, v.bookingQuery.parse(req.query)),
    ),
  bookingDetail: async (req, res) =>
    ok(res, await rentals.bookingDetail(req.account, id(req))),
  cancel: async (req, res) =>
    ok(res, await rentals.transition(req.account, id(req), "Cancelled")),
  transition: async (req, res) =>
    ok(
      res,
      await rentals.transition(
        req.account,
        id(req),
        v.transition.parse(req.body).status,
      ),
    ),
  blocks: async (req, res) =>
    res.json(
      await rentals.blocks(req.account, id(req), v.blockQuery.parse(req.query)),
    ),
  addBlock: async (req, res) =>
    ok(
      res,
      await rentals.addBlock(req.account, id(req), v.block.parse(req.body)),
      201,
    ),
  removeBlock: async (req, res) =>
    ok(
      res,
      await rentals.removeBlock(
        req.account,
        id(req),
        v.uuid.parse(req.params.blockId),
      ),
    ),
  dashboard: async (req, res) => ok(res, await rentals.dashboard(req.account)),
};
