const dotenv = require('dotenv');
const path = require('path');

dotenv.config({ path: path.resolve(__dirname, '../../.env') });

const env = {
  port: parseInt(process.env.PORT || '5000', 10),
  nodeEnv: process.env.NODE_ENV || 'development',
  mongoUri: process.env.MONGO_URI || 'mongodb://127.0.0.1:27017/car_adda',
  jwtSecret: process.env.JWT_SECRET || 'dev_only_change_this_secret_in_production',
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '7d',
  corsOrigin: process.env.CORS_ORIGIN || '*',
  bookingHoldMinutes: parseInt(process.env.BOOKING_HOLD_MINUTES || '15', 10),
  uploadDir: process.env.UPLOAD_DIR || 'uploads',
};

if (env.nodeEnv === 'production' && (!process.env.JWT_SECRET || process.env.JWT_SECRET.length < 32)) {
  throw new Error('JWT_SECRET must be at least 32 characters in production');
}

module.exports = env;
