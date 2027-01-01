const jwt = require('jsonwebtoken');
const bcrypt = require('bcryptjs');
const env = require('../config/env');
const User = require('../models/User');
const Adda = require('../models/Adda');
const Stand = require('../models/Stand');
const Bus = require('../models/Bus');
const BusCompany = require('../models/BusCompany');
const Notification = require('../models/Notification');
const AppError = require('../utils/appError');
const asyncHandler = require('../utils/asyncHandler');
const { generateOtpCode } = require('../utils/bookingUtils');
const { recordActivity } = require('../utils/activityHelper');

function signToken(user) {
  return jwt.sign(
    {
      sub: user._id.toString(),
      role: user.role,
      adda: user.adda?._id ? String(user.adda._id) : user.adda ? String(user.adda) : null,
      stand: user.stand?._id ? String(user.stand._id) : user.stand ? String(user.stand) : null,
    },
    env.jwtSecret,
    { expiresIn: env.jwtExpiresIn }
  );
}

function escapeRegex(value) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

async function findUserByIdentifier(identifier) {
  const clean = String(identifier).trim();
  const query = clean.includes('@')
    ? { email: clean.toLowerCase() }
    : { phone: new RegExp(`^${escapeRegex(clean)}$`, 'i') };
  return User.findOne(query)
    .select('+passwordHash +otpCodeHash +otpExpiresAt +otpVerified')
    .populate('adda', 'name code city status')
    .populate('stand', 'name code status');
}

const lookupAddaByCode = asyncHandler(async (req, res) => {
  const code = String(req.params.code || '').trim().toUpperCase();
  if (!code) {
    throw new AppError('Adda code is required.', 400, 'VALIDATION_ERROR');
  }
  const adda = await Adda.findOne({ code, status: 'active' });
  if (!adda) {
    throw new AppError('No active Adda found for this code.', 404, 'ADDA_NOT_FOUND');
  }
  const stands = await Stand.find({ adda: adda._id, status: 'active' }).sort({ name: 1 });
  res.json({
    success: true,
    data: {
      adda: {
        _id: adda._id,
        name: adda.name,
        code: adda.code,
        city: adda.city,
        location: adda.location,
      },
      stands,
    },
  });
});

const register = asyncHandler(async (req, res) => {
  const { fullName, email, phone, password, city } = req.body;

  const existing = await User.findOne({
    $or: [{ email: email.toLowerCase() }, { phone: phone.trim() }],
  });
  if (existing) {
    throw new AppError('An account with this email or phone number already exists.', 409, 'USER_EXISTS');
  }

  const passwordHash = await User.hashPassword(password);
  const user = await User.create({
    fullName,
    email: email.toLowerCase(),
    phone: phone.trim(),
    passwordHash,
    city: city || 'Peshawar',
    savedPaymentMethods: [
      {
        type: 'cash_counter',
        label: 'Cash at Terminal / Pickup',
        maskedIdentifier: 'Pay in PKR',
        isDefault: true,
      },
    ],
  });

  await Notification.create({
    user: user._id,
    title: 'Welcome to Mardan Adda',
    message: 'Your account has been registered.',
    category: 'system',
  });

  const token = signToken(user);
  res.status(201).json({
    success: true,
    data: { token, user },
  });
});

const registerStaff = asyncHandler(async (req, res) => {
  const {
    fullName,
    email,
    phone,
    password,
    role,
    addaCode,
    standId,
    licenseNumber,
    vehicleName,
    vehicleRegistrationNumber,
    vehicleCategory,
    vehicleModel,
    vehicleCapacity,
  } = req.body;

  if (!['manager', 'monshi', 'driver'].includes(role)) {
    throw new AppError('Registration role must be manager, monshi, or driver.', 400, 'INVALID_ROLE');
  }
  if (!fullName || !email || !phone || !password || String(password).length < 6 || !addaCode) {
    throw new AppError('Full name, email, phone, password (6+ chars), and Adda Code are required.', 400, 'VALIDATION_ERROR');
  }

  const normalizedCode = String(addaCode).trim().toUpperCase();
  const adda = await Adda.findOne({ code: normalizedCode });
  if (!adda) {
    throw new AppError(`Invalid Adda Code (${normalizedCode}). Please check with your Adda administrator.`, 404, 'ADDA_NOT_FOUND');
  }
  if (adda.status !== 'active') {
    throw new AppError('This Adda is currently inactive.', 403, 'ADDA_INACTIVE');
  }

  let stand = null;
  if (role === 'monshi' || role === 'driver') {
    if (!standId) {
      throw new AppError('Please select a Bus Stand inside your Adda.', 400, 'STAND_REQUIRED');
    }
    stand = await Stand.findOne({ _id: standId, adda: adda._id, status: 'active' });
    if (!stand) {
      throw new AppError('Selected stand does not belong to this Adda or is inactive.', 400, 'INVALID_STAND');
    }
  } else if (standId) {
    stand = await Stand.findOne({ _id: standId, adda: adda._id });
  }

  const cleanEmail = String(email).toLowerCase().trim();
  const cleanPhone = String(phone).trim();
  const existing = await User.findOne({ $or: [{ email: cleanEmail }, { phone: cleanPhone }] });
  if (existing) {
    throw new AppError('An account with this email or phone already exists.', 409, 'USER_EXISTS');
  }

  let cleanReg = '';
  if (role === 'driver') {
    cleanReg = String(vehicleRegistrationNumber || '').toUpperCase().trim();
    if (!vehicleName || !cleanReg) {
      throw new AppError('Vehicle name and registration number are required for Driver signup.', 400, 'VEHICLE_REQUIRED');
    }
    const existingVehicle = await Bus.findOne({ registrationNumber: cleanReg });
    if (existingVehicle) {
      throw new AppError(`Vehicle plate ${cleanReg} is already registered.`, 409, 'VEHICLE_EXISTS');
    }
  }

  const files = req.files || {};
  const avatarFile = Array.isArray(files.avatar) ? files.avatar[0] : null;
  const vehicleFile = Array.isArray(files.vehiclePhoto) ? files.vehiclePhoto[0] : null;
  const avatarUrl = avatarFile ? `/uploads/${avatarFile.filename}` : '';

  const passwordHash = await User.hashPassword(password);
  const user = await User.create({
    fullName: String(fullName).trim(),
    email: cleanEmail,
    phone: cleanPhone,
    passwordHash,
    role,
    adda: adda._id,
    stand: stand?._id || null,
    approvalStatus: 'pending',
    isActive: true,
    isVerified: false,
    city: adda.city || 'Mardan',
    avatarUrl,
    licenseNumber: licenseNumber ? String(licenseNumber).trim() : '',
    assignedVehicle: cleanReg,
  });

  let createdVehicle = null;
  if (role === 'driver') {
    let company = await BusCompany.findOne();
    if (!company) {
      company = await BusCompany.create({ name: adda.name, code: adda.code, headquartersCity: adda.city });
    }
    const busType = ['Sleeper', 'Luxury', 'Standard', 'Executive', 'Hiace', 'Van', 'Coaster'].includes(vehicleCategory)
      ? vehicleCategory
      : 'Standard';
    const layoutType = busType === 'Sleeper' ? 'sleeper_2x1' : busType === 'Luxury' ? 'luxury_2x1' : 'standard_2x2';
    const primaryImage = vehicleFile
      ? `/uploads/${vehicleFile.filename}`
      : busType === 'Sleeper'
        ? 'asset:sleeper_bus'
        : busType === 'Luxury'
          ? 'asset:luxury_coach'
          : 'asset:standard_bus';

    createdVehicle = await Bus.create({
      company: company._id,
      adda: adda._id,
      stand: stand._id,
      ownerDriver: user._id,
      name: String(vehicleName).trim(),
      registrationNumber: cleanReg,
      busType,
      layoutType,
      vehicleModel: vehicleModel ? String(vehicleModel).trim() : '',
      totalSeats: Math.min(65, Math.max(10, Number(vehicleCapacity) || 18)),
      amenities: ['AC'],
      primaryImage,
      images: [primaryImage],
      approvalStatus: 'pending',
      isDemo: false,
    });
  }

  const managers = await User.find({
    $or: [
      { role: 'super_admin', isActive: true },
      { role: 'admin', isActive: true },
      { role: 'manager', adda: adda._id, isActive: true, approvalStatus: 'approved' },
    ],
  }).select('_id');

  await recordActivity({
    actor: user,
    action: 'STAFF_REGISTERED',
    addaId: adda._id,
    standId: stand?._id || null,
    targetModel: 'User',
    targetId: user._id,
    summary: `New ${role} registration: ${user.fullName} (${adda.code}${stand ? ` / ${stand.name}` : ''})`,
    metadata: { role, addaCode: adda.code, vehicleId: createdVehicle?._id || null },
    realtimeEvent: 'staff:registered',
    realtimePayload: { userId: user._id, fullName: user.fullName, role, addaId: adda._id, approvalStatus: 'pending' },
    notifyUsers: managers.map((m) => m._id),
    notificationTitle: `New ${role.toUpperCase()} Request (${adda.name})`,
    notificationMessage: `${user.fullName} requested to join ${adda.name}. Review in Staff Approvals.`,
    notificationCategory: 'system',
  });

  if (createdVehicle) {
    await recordActivity({
      actor: user,
      action: 'VEHICLE_REGISTERED',
      addaId: adda._id,
      standId: stand._id,
      targetModel: 'Bus',
      targetId: createdVehicle._id,
      summary: `Vehicle ${createdVehicle.name} (${createdVehicle.registrationNumber}) awaiting approval`,
      metadata: { busId: createdVehicle._id, registrationNumber: createdVehicle.registrationNumber },
      realtimeEvent: 'vehicle:registered',
      realtimePayload: { vehicleId: createdVehicle._id, registrationNumber: createdVehicle.registrationNumber, addaId: adda._id },
    });
  }

  res.status(201).json({
    success: true,
    data: {
      pendingApproval: true,
      message: 'Registration submitted! Your account is awaiting verification and approval.',
      user: user.toJSON(),
      vehicle: createdVehicle,
    },
  });
});

const login = asyncHandler(async (req, res) => {
  const { identifier, password } = req.body;
  const user = await findUserByIdentifier(identifier);

  if (!user || !(await user.comparePassword(password))) {
    throw new AppError('Invalid credentials. Please check your email/phone and password.', 401, 'INVALID_CREDENTIALS');
  }

  if (!user.isActive) {
    throw new AppError('This account has been deactivated.', 403, 'ACCOUNT_DISABLED');
  }

  if (user.approvalStatus === 'pending') {
    throw new AppError(
      'آپ کا اکاؤنٹ ابھی منظوری کے مرحلے میں ہے۔ براہِ کرم منیجر یا سپر ایڈمن کی تصدیق کا انتظار کریں۔ (Account pending approval)',
      403,
      'PENDING_APPROVAL'
    );
  }

  if (user.approvalStatus === 'rejected') {
    throw new AppError(
      user.rejectionReason || 'آپ کی رجسٹریشن درخواست مسترد کر دی گئی ہے۔ (Registration rejected)',
      403,
      'ACCOUNT_REJECTED'
    );
  }

  const token = signToken(user);
  res.json({
    success: true,
    data: {
      token,
      user: user.toJSON(),
    },
  });
});

const forgotPassword = asyncHandler(async (req, res) => {
  const { identifier } = req.body;
  const user = await findUserByIdentifier(identifier);

  if (!user) {
    throw new AppError('No account found with that email or phone number.', 404, 'USER_NOT_FOUND');
  }

  const otp = generateOtpCode();
  const otpSalt = await bcrypt.genSalt(10);
  user.otpCodeHash = await bcrypt.hash(otp, otpSalt);
  user.otpExpiresAt = new Date(Date.now() + 10 * 60 * 1000);
  user.otpVerified = false;
  await user.save();

  const responseData = {
    message: 'A 6-digit verification OTP has been generated and is valid for 10 minutes.',
    expiresInSeconds: 600,
  };

  if (env.nodeEnv !== 'production') {
    responseData.devOtpPreview = otp;
  }

  res.json({ success: true, data: responseData });
});

const verifyOtp = asyncHandler(async (req, res) => {
  const { identifier, otp } = req.body;
  const user = await findUserByIdentifier(identifier);

  if (!user || !user.otpCodeHash || !user.otpExpiresAt) {
    throw new AppError('No active OTP request found. Please request a new OTP.', 400, 'OTP_NOT_REQUESTED');
  }

  if (user.otpExpiresAt < new Date()) {
    throw new AppError('OTP has expired. Please request a new one.', 400, 'OTP_EXPIRED');
  }

  const valid = await bcrypt.compare(String(otp).trim(), user.otpCodeHash);
  if (!valid) {
    throw new AppError('Invalid OTP code.', 400, 'INVALID_OTP');
  }

  user.otpVerified = true;
  await user.save();

  res.json({
    success: true,
    data: { verified: true, message: 'OTP verified successfully. You may now reset your password.' },
  });
});

const resetPassword = asyncHandler(async (req, res) => {
  const { identifier, otp, newPassword } = req.body;
  const user = await findUserByIdentifier(identifier);

  if (!user || !user.otpCodeHash || !user.otpExpiresAt || user.otpExpiresAt < new Date()) {
    throw new AppError('OTP session expired or invalid. Please restart password reset.', 400, 'OTP_EXPIRED');
  }

  const valid = await bcrypt.compare(String(otp).trim(), user.otpCodeHash);
  if (!valid) {
    throw new AppError('Invalid OTP code.', 400, 'INVALID_OTP');
  }

  user.passwordHash = await User.hashPassword(newPassword);
  user.otpCodeHash = undefined;
  user.otpExpiresAt = undefined;
  user.otpVerified = false;
  await user.save();

  res.json({
    success: true,
    data: { message: 'Password reset successfully. Please log in with your new password.' },
  });
});

module.exports = {
  lookupAddaByCode,
  register,
  registerStaff,
  login,
  forgotPassword,
  verifyOtp,
  resetPassword,
};
