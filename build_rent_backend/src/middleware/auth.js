const jwt = require("jsonwebtoken");
const env = require("../config/env");
const { Account, Session } = require("../models");
const { fail } = require("../utils/errors");
async function authenticate(req, res, next) {
  const match = /^Bearer ([^ ]+)$/.exec(req.headers.authorization || "");
  if (!match)
    fail(401, "UNAUTHENTICATED", "Send Authorization: Bearer <accessToken>");
  let payload;
  try {
    payload = jwt.verify(match[1], env.ACCESS_TOKEN_SECRET, {
      algorithms: ["HS256"],
      issuer: "buildrent",
      audience: "buildrent-app",
    });
  } catch {
    fail(401, "UNAUTHENTICATED", "Invalid or expired access token");
  }
  const session = await Session.findByPk(payload.sid);
  if (
    !session ||
    session.accountId !== payload.sub ||
    session.revokedAt ||
    session.expiresAt <= new Date()
  )
    fail(401, "UNAUTHENTICATED", "Session revoked or expired");
  req.account = await Account.findByPk(payload.sub);
  if (!req.account) fail(401, "UNAUTHENTICATED", "Account unavailable");
  req.session = session;
  next();
}
const role = (allowed) => (req, res, next) => {
  if (req.account.role !== allowed)
    fail(403, "FORBIDDEN", `${allowed} role required`);
  next();
};
module.exports = { authenticate, role };
