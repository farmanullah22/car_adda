const mongoose = require('mongoose');

const tripExpenseSchema = new mongoose.Schema(
  {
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
      enum: ['fuel', 'toll', 'maintenance', 'food', 'other'],
      default: 'fuel',
    },
    amountPkr: {
      type: Number,
      required: true,
      min: 1,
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
