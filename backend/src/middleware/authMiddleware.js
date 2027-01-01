const jwt = require('jsonwebtoken');
const env = require('../config/env');
const User = require('../models/User');
const AppError = require('../utils/appError');
const asyncHandler = require('../utils/asyncHandler');

const protect = asyncHandler(async (req, _res, next) => {
  const authHeader = req.headers.authorization || '';
  if (!authHeader.startsWith('Bearer ')) {
    throw new AppError('Authentication required. Please log in.', 401, 'UNAUTHORIZED');
  }

  const token = authHeader.slice(7).trim();
  let decoded;
  try {
    decoded = jwt.verify(token, env.jwtSecret);
  } catch {
    throw new AppError('Invalid or expired session token.', 401, 'INVALID_TOKEN');
  }

  const user = await User.findById(decoded.sub).populate('adda', 'name code city status').populate('stand', 'name code status');
  if (!user || !user.isActive) {
    throw new AppError('User account not found or deactivated.', 401, 'ACCOUNT_INACTIVE');
  }

  if (user.approvalStatus === 'pending') {
    throw new AppError('Your staff account is pending approval by your Manager or Super Admin.', 403, 'PENDING_APPROVAL');
  }
  if (user.approvalStatus === 'rejected') {
    throw new AppError('Your staff registration request was rejected.', 403, 'ACCOUNT_REJECTED');
  }

  req.user = user;
  next();
});

const requireRole = (...roles) => (req, _res, next) => {
  if (!req.user || !roles.includes(req.user.role)) {
    return next(new AppError('Insufficient permissions for this action.', 403, 'FORBIDDEN'));
  }
  return next();
};

const isSuperAdmin = (user) => Boolean(user && (user.role === 'super_admin' || (user.role === 'admin' && !user.adda)));

/**
 * Returns server-enforced Mongoose filter { adda, stand } for the requesting user.
 * Never trusts client-supplied addaId / standId unless the caller is Super Admin (or Manager scoping to an owned stand).
 */
function buildAddaScope(req, { allowOptionalStandQuery = false } = {}) {
  if (isSuperAdmin(req.user)) {
    const scope = {};
    if (req.query?.addaId) scope.adda = req.query.addaId;
    if (req.query?.standId) scope.stand = req.query.standId;
    return scope;
  }

  const addaId = req.user?.adda?._id || req.user?.adda || null;
  if (!addaId) {
    throw new AppError('No Adda has been assigned to your account.', 403, 'ADDA_NOT_ASSIGNED');
  }

  const scope = { adda: addaId };
  if (req.user.role === 'monshi' || req.user.role === 'driver') {
    const standId = req.user?.stand?._id || req.user?.stand || null;
    if (standId) scope.stand = standId;
  } else if (allowOptionalStandQuery && req.query?.standId) {
    scope.stand = req.query.standId;
  }
  return scope;
}

module.exports = {
  protect,
  requireRole,
  isSuperAdmin,
  buildAddaScope,
};
