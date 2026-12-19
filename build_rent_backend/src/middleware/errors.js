const { ZodError } = require("zod");
module.exports = (err, req, res, next) => {
  if (res.headersSent) return next(err);
  let status = err.status || 500,
    code = err.code || "INTERNAL_ERROR",
    message = err.message,
    details;
  if (err instanceof ZodError) {
    status = 422;
    code = "VALIDATION_ERROR";
    message = "Invalid request";
    details = err.issues.map((i) => ({
      field: i.path.join("."),
      message: i.message,
    }));
  } else if (err.name === "SequelizeUniqueConstraintError") {
    status = 409;
    code = "DUPLICATE";
    message = "An account or active booking with these details already exists";
  } else if (
    ["23514", "23503", "23P01", "40001", "40P01"].includes(err.original?.code)
  ) {
    status = 409;
    code = "DATABASE_CONFLICT";
    message = "Operation conflicts with database constraints; reload and retry";
  } else if (err.type === "entity.parse.failed") {
    status = 400;
    code = "INVALID_JSON";
    message = "Invalid JSON body";
  } else if (err.type === "entity.too.large") {
    status = 413;
    code = "PAYLOAD_TOO_LARGE";
    message = "Request body exceeds 32 KB";
  }
  if (status >= 500) {
    code = "INTERNAL_ERROR";
    message = "Unexpected server error";
    console.error(
      JSON.stringify({
        event: "request_error",
        requestId: req.requestId,
        type: err.name,
        dbCode: err.original?.code,
      }),
    );
  }
  res
    .status(status)
    .json({
      error: {
        code,
        message,
        ...(details ? { details } : {}),
        requestId: req.requestId,
      },
    });
};
