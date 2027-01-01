const mongoose = require('mongoose');

const carBookingSchema = new mongoose.Schema(
  {
    adda: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Adda',
      default: null,
      index: true,
    },
    stand: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Stand',
      default: null,
      index: true,
    },
    driver: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
      index: true,
    },
    bookingCode: {
      type: String,
      required: true,
      unique: true,
      index: true,
    },
    user: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    car: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Car',
      required: true,
      index: true,
    },
    tripType: {
      type: String,
      enum: ['one_way', 'round_trip'],
      default: 'round_trip',
    },
    pickupLocation: {
      type: String,
      required: true,
      trim: true,
    },
    destination: {
      type: String,
      required: true,
      trim: true,
    },
    pickupDate: {
      type: Date,
      required: true,
      index: true,
    },
    pickupTime: {
      type: String,
      required: true,
      trim: true,
    },
    returnDate: {
      type: Date,
      required: true,
      index: true,
    },
    withDriver: {
      type: Boolean,
      default: true,
    },
    customerDetails: {
      fullName: { type: String, required: true, trim: true },
      phone: { type: String, required: true, trim: true },
      email: { type: String, required: true, trim: true, lowercase: true },
      cnicNumber: { type: String, trim: true, default: '' },
      drivingLicenseNumber: { type: String, trim: true, default: '' },
      notes: { type: String, trim: true, default: '' },
    },
    currency: { type: String, default: 'PKR' },
    daysCount: { type: Number, required: true, min: 1 },
    basePricePkr: { type: Number, required: true },
    driverFeePkr: { type: Number, default: 0 },
    taxPkr: { type: Number, required: true },
    serviceChargePkr: { type: Number, required: true },
    totalPkr: { type: Number, required: true },
    status: {
      type: String,
      enum: ['pending_payment', 'confirmed', 'completed', 'cancelled', 'expired'],
      default: 'pending_payment',
      index: true,
    },
    paymentMethod: {
      type: String,
      enum: ['cash_counter', 'card', 'easypaisa', 'jazzcash'],
      default: 'cash_counter',
    },
    paymentStatus: {
      type: String,
      enum: ['unpaid', 'pending_counter', 'awaiting_gateway', 'paid', 'refund_pending', 'refunded'],
      default: 'unpaid',
    },
    expiresAt: {
      type: Date,
      default: null,
    },
    qrPayload: {
      type: String,
      default: '',
    },
    cancellationReason: {
      type: String,
      default: '',
    },
    cancelledAt: {
      type: Date,
      default: null,
    },
    refundAmountPkr: {
      type: Number,
      default: 0,
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('CarBooking', carBookingSchema);
