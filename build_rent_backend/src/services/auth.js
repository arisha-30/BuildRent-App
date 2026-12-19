const crypto = require("node:crypto");
const bcrypt = require("bcryptjs");
const jwt = require("jsonwebtoken");
const { db, Account, Session } = require("../models");
const env = require("../config/env");
const { fail } = require("../utils/errors");
const publicAccount = (a) => ({
  id: a.id,
  firstName: a.firstName,
  lastName: a.lastName,
  email: a.email,
  role: a.role,
});
const hash = (token) => crypto.createHash("sha256").update(token).digest("hex");
async function issue(account, transaction, familyId = crypto.randomUUID()) {
  const refreshToken = crypto.randomBytes(48).toString("hex");
  const session = await Session.create(
    {
      accountId: account.id,
      familyId,
      tokenHash: hash(refreshToken),
      expiresAt: new Date(Date.now() + env.REFRESH_TOKEN_DAYS * 86400000),
    },
    { transaction },
  );
  const accessToken = jwt.sign({ sid: session.id }, env.ACCESS_TOKEN_SECRET, {
    subject: account.id,
    expiresIn: env.ACCESS_TOKEN_SECONDS,
    issuer: "buildrent",
    audience: "buildrent-app",
    algorithm: "HS256",
  });
  return {
    account: publicAccount(account),
    accessToken,
    refreshToken,
    tokenType: "Bearer",
    expiresIn: env.ACCESS_TOKEN_SECONDS,
  };
}
async function register(body) {
  const passwordHash = await bcrypt.hash(body.password, 12);
  return db.transaction(async (transaction) => {
    const account = await Account.create(
      { ...body, passwordHash },
      { transaction },
    );
    return issue(account, transaction);
  });
}
// A fixed-cost dummy comparison avoids a fast exit for unknown addresses.
const dummy = bcrypt.hashSync("not-a-user-password", 12);
async function login(body) {
  const account = await Account.findOne({ where: { email: body.email } });
  const valid = await bcrypt.compare(
    body.password,
    account?.passwordHash || dummy,
  );
  if (!account || !valid)
    fail(401, "INVALID_CREDENTIALS", "Email or password is incorrect");
  return db.transaction((t) => issue(account, t));
}
async function refresh(token) {
  const result = await db.transaction(async (transaction) => {
    const probe = await Session.findOne({
      where: { tokenHash: hash(token) },
      transaction,
    });
    if (!probe) return null;
    // Lock account before session, serializing every rotation/logout within this account.
    const account = await Account.findByPk(probe.accountId, {
      transaction,
      lock: transaction.LOCK.UPDATE,
    });
    const session = await Session.findByPk(probe.id, {
      transaction,
      lock: transaction.LOCK.UPDATE,
    });
    if (session.revokedAt || session.expiresAt <= new Date()) {
      await Session.update(
        { revokedAt: new Date() },
        { where: { familyId: session.familyId }, transaction },
      );
      return null;
    }
    await session.update({ revokedAt: new Date() }, { transaction });
    return issue(account, transaction, session.familyId);
  });
  if (!result)
    fail(401, "INVALID_REFRESH", "Refresh token expired, revoked or reused");
  return result;
}
async function logout(account, session) {
  await db.transaction(async (transaction) => {
    await Account.findByPk(account.id, {
      transaction,
      lock: transaction.LOCK.UPDATE,
    });
    await Session.update(
      { revokedAt: new Date() },
      {
        where: { accountId: account.id, familyId: session.familyId },
        transaction,
      },
    );
  });
  return { message: "Logged out" };
}
module.exports = { publicAccount, register, login, refresh, logout };
