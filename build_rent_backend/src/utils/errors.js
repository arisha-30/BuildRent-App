class ApiError extends Error {
  constructor(status, code, message) {
    super(message);
    this.status = status;
    this.code = code;
  }
}
const fail = (status, code, message) => {
  throw new ApiError(status, code, message);
};
const found = (x) => x || fail(404, "NOT_FOUND", "Resource not found");
module.exports = { ApiError, fail, found };
