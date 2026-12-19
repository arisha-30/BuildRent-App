const router = require("express").Router();
const c = require("../controllers");
const { authenticate, role } = require("../middleware/auth");
const { rateLimit } = require("express-rate-limit");
const authLimit = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 100,
  standardHeaders: "draft-8",
  legacyHeaders: false,
  message: {
    error: {
      code: "RATE_LIMITED",
      message: "Too many authentication requests; try again later",
    },
  },
});
router.post("/auth/register", authLimit, c.register);
router.post("/auth/login", authLimit, c.login);
router.post("/auth/refresh", authLimit, c.refresh);
router.get("/auth/me", authenticate, c.me);
router.post("/auth/logout", authenticate, c.logout);
router.get("/equipment", c.catalog);
router.get("/equipment/:id", c.detail);
router.use("/customer", authenticate, role("customer"));
router.post("/customer/bookings", c.request);
router.get("/customer/bookings", c.bookings);
router.get("/customer/bookings/:id", c.bookingDetail);
router.post("/customer/bookings/:id/cancel", c.cancel);
router.use("/vendor", authenticate, role("vendor"));
router.get("/vendor/dashboard", c.dashboard);
router.get("/vendor/equipment", c.inventory);
router.post("/vendor/equipment", c.createEquipment);
router.get("/vendor/equipment/:id", c.vendorDetail);
router.patch("/vendor/equipment/:id", c.editEquipment);
router.post("/vendor/equipment/:id/archive", c.archive);
router.get("/vendor/bookings", c.bookings);
router.get("/vendor/bookings/:id", c.bookingDetail);
router.patch("/vendor/bookings/:id/status", c.transition);
router.get("/vendor/equipment/:id/blocks", c.blocks);
router.post("/vendor/equipment/:id/blocks", c.addBlock);
router.delete("/vendor/equipment/:id/blocks/:blockId", c.removeBlock);
module.exports = router;
