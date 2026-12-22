const mongoose = require('mongoose');

const tripSettlementSchema = new mongoose.Schema(
  {
    schedule: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'BusSchedule',
      required: true,
      unique: true,
      index: true,
    },
    driver: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
      index: true,
    },
    settledBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    grossFarePkr: { type: Number, default: 0 },
    addaCommissionPkr: { type: Number, default: 0 },
    driverExpensesPkr: { type: Number, default: 0 },
    netDriverPayoutPkr: { type: Number, default: 0 },
    notes: { type: String, default: '', trim: true },
    status: {
      type: String,
      enum: ['pending', 'settled'],
      default: 'settled',
    },
    settledAt: { type: Date, default: Date.now },
  },
  { timestamps: true }
);

module.exports = mongoose.model('TripSettlement', tripSettlementSchema);
