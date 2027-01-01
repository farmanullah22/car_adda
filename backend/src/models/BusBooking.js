const mongoose = require('mongoose');

const passengerSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true },
    age: { type: Number, required: true, min: 1, max: 120 },
    gender: { type: String, enum: ['Male', 'Female', 'Other'], required: true },
    seatNumber: { type: String, required: true },
    contactPhone: { type: String, trim: true },
    email: { type: String, trim: true, lowercase: true },
  },
  { _id: false }
);

const busBookingSchema = new mongoose.Schema(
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
    schedule: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'BusSchedule',
      required: true,
      index: true,
    },
    returnSchedule: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'BusSchedule',
      default: null,
    },
    tripType: {
      type: String,
      enum: ['one_way', 'round_trip'],
      default: 'one_way',
    },
    seatIds: [
      {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'BusSeat',
      },
    ],
    seatNumbers: [
      {
        type: String,
      },
    ],
    returnSeatIds: [
      {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'BusSeat',
      },
    ],
    returnSeatNumbers: [
      {
        type: String,
      },
    ],
    passengers: {
      type: [passengerSchema],
      validate: [(v) => v.length > 0, 'At least one passenger is required'],
    },
    contactName: { type: String, required: true, trim: true },
    contactPhone: { type: String, required: true, trim: true },
    contactEmail: { type: String, required: true, trim: true, lowercase: true },
    boardingPoint: { type: String, default: '' },
    droppingPoint: { type: String, default: '' },
    currency: { type: String, default: 'PKR' },
    subtotalPkr: { type: Number, required: true },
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
      index: true,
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

module.exports = mongoose.model('BusBooking', busBookingSchema);
