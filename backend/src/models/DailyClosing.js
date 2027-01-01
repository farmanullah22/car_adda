const mongoose = require('mongoose');

const dailyClosingSchema = new mongoose.Schema(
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
    dateKey: {
      type: String, // YYYY-MM-DD
      required: true,
      index: true,
    },
    closedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
    verifiedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
    },
    busRevenuePkr: { type: Number, default: 0 },
    carRevenuePkr: { type: Number, default: 0 },
    totalCollectionPkr: { type: Number, default: 0 },
    addaCommissionPkr: { type: Number, default: 0 },
    approvedExpensesPkr: { type: Number, default: 0 },
    netCashHandoverPkr: { type: Number, default: 0 },
    cashCountedPkr: { type: Number, required: true, min: 0 },
    variancePkr: { type: Number, default: 0 },
    notes: { type: String, default: '', trim: true },
    status: {
      type: String,
      enum: ['submitted', 'verified'],
      default: 'submitted',
    },
    verifiedAt: { type: Date, default: null },
  },
  { timestamps: true }
);

module.exports = mongoose.model('DailyClosing', dailyClosingSchema);
