const env = require("../config/env");
const today = () =>
  new Intl.DateTimeFormat("en-CA", {
    timeZone: env.BUSINESS_TIMEZONE,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
  }).format(new Date());
const days = (start, end) =>
  (Date.parse(end + "T00:00:00Z") - Date.parse(start + "T00:00:00Z")) /
    86400000 +
  1;
const offset = (n) =>
  new Date(Date.parse(today() + "T00:00:00Z") + n * 86400000)
    .toISOString()
    .slice(0, 10);
module.exports = { today, days, offset };
