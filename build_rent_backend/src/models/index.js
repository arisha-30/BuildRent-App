const { Sequelize, DataTypes: D } = require("sequelize");
const env = require("../config/env");
const db = new Sequelize(require("../config/database")[env.NODE_ENV]);
const id = () => ({ type: D.UUID, primaryKey: true, defaultValue: D.UUIDV4 });
const str = (n = 255) => ({ type: D.STRING(n), allowNull: false });
const define = (name, attributes) =>
  db.define(name, attributes, { tableName: name, timestamps: true });
const Account = define("accounts", {
  id: id(),
  firstName: str(80),
  lastName: str(80),
  email: str(254),
  role: str(16),
  passwordHash: str(),
});
const Equipment = define("equipment", {
  id: id(),
  vendorId: { type: D.UUID, allowNull: false },
  name: str(120),
  imageUrl: str(2048),
  category: str(80),
  description: { type: D.TEXT, allowNull: false },
  location: str(120),
  condition: str(40),
  pricePerDay: { type: D.INTEGER, allowNull: false },
  rating: { type: D.STRING(16) },
  available: { type: D.BOOLEAN, allowNull: false, defaultValue: true },
  archivedAt: D.DATE,
});
const Booking = define("bookings", {
  id: id(),
  customerId: { type: D.UUID, allowNull: false },
  customerEmail: str(254),
  vendorId: { type: D.UUID, allowNull: false },
  equipmentId: { type: D.UUID, allowNull: false },
  equipment: { type: D.JSONB, allowNull: false },
  startDate: { type: D.DATEONLY, allowNull: false },
  endDate: { type: D.DATEONLY, allowNull: false },
  status: str(16),
  pricePerDay: { type: D.INTEGER, allowNull: false },
  durationDays: { type: D.INTEGER, allowNull: false },
  totalAmount: { type: D.INTEGER, allowNull: false },
});
const Block = define("availability_blocks", {
  id: id(),
  equipmentId: { type: D.UUID, allowNull: false },
  startDate: { type: D.DATEONLY, allowNull: false },
  endDate: { type: D.DATEONLY, allowNull: false },
  reason: { type: D.STRING(300), allowNull: false, defaultValue: "" },
});
const Session = define("refresh_sessions", {
  id: id(),
  accountId: { type: D.UUID, allowNull: false },
  familyId: { type: D.UUID, allowNull: false },
  tokenHash: str(64),
  expiresAt: { type: D.DATE, allowNull: false },
  revokedAt: D.DATE,
});
Account.hasMany(Equipment, { foreignKey: "vendorId" });
Equipment.belongsTo(Account, { foreignKey: "vendorId", as: "vendor" });
Account.hasMany(Booking, { foreignKey: "customerId" });
Booking.belongsTo(Account, { foreignKey: "customerId", as: "customer" });
Booking.belongsTo(Account, { foreignKey: "vendorId", as: "vendor" });
Booking.belongsTo(Equipment, { foreignKey: "equipmentId", as: "listing" });
Equipment.hasMany(Block, { foreignKey: "equipmentId" });
Block.belongsTo(Equipment, { foreignKey: "equipmentId" });
Account.hasMany(Session, { foreignKey: "accountId" });
Session.belongsTo(Account, { foreignKey: "accountId" });
module.exports = { db, Account, Equipment, Booking, Block, Session };
