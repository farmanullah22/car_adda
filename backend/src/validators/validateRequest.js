const { validationResult } = require('express-validator');
const AppError = require('../utils/appError');

function validateRequest(req, _res, next) {
  const errors = validationResult(req);
  if (!errors.isEmpty()) {
    const details = errors.array().map((e) => ({
      field: e.path,
      message: e.msg,
    }));
    return next(new AppError(details[0].message, 400, 'VALIDATION_ERROR', details));
  }
  return next();
}

module.exports = validateRequest;
