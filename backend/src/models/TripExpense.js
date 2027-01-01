const mongoose = require('mongoose');

const tripExpenseSchema = new mongoose.Schema(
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
      required: true,
      index: true,
    },
    schedule: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'BusSchedule',
      default: null,
    },
    vehicleLabel: {
      type: String,
      default: '',
      trim: true,
    },
    category: {
      type: String,
      enum: ['fuel', 'food', 'toll', 'maintenance', 'repair', 'parking', 'other'],
      default: 'fuel',
    },
    amountPkr: {
      type: Number,
      required: true,
      min: 1,
    },
    expenseDate: {
      type: Date,
      default: Date.now,
      index: true,
    },
    expenseTime: {
      type: String,
      default: '',
      trim: true,
    },
    receiptImageUrl: {
      type: String,
      default: '',
      trim: true,
    },
    notes: {
      type: String,
      default: '',
      trim: true,
    },
    status: {
      type: String,
      enum: ['pending', 'approved', 'rejected'],
      default: 'pending',
      index: true,
    },
    reviewedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
    },
    reviewedAt: {
      type: Date,
      default: null,
    },
    rejectionReason: {
      type: String,
      default: '',
      trim: true,
    },
    loggedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('TripExpense', tripExpenseSchema);
