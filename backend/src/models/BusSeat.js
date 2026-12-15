const mongoose = require('mongoose');

const busSeatSchema = new mongoose.Schema(
  {
    schedule: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'BusSchedule',
      required: true,
      index: true,
    },
    seatNumber: {
      type: String,
      required: true,
      trim: true,
    },
    deck: {
      type: String,
      enum: ['lower', 'upper'],
      default: 'lower',
    },
    seatType: {
      type: String,
      enum: ['single_sleeper', 'double_sleeper', 'window', 'aisle'],
      required: true,
    },
    row: {
      type: Number,
      required: true,
    },
    column: {
      type: Number,
      required: true,
    },
    pricePkr: {
      type: Number,
      required: true,
      min: 100,
    },
    status: {
      type: String,
      enum: ['available', 'held', 'booked'],
      default: 'available',
      index: true,
    },
    heldUntil: {
      type: Date,
      default: null,
    },
    bookedByBooking: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'BusBooking',
      default: null,
    },
  },
  { timestamps: true }
);

busSeatSchema.index({ schedule: 1, seatNumber: 1 }, { unique: true });
busSeatSchema.index({ schedule: 1, status: 1 });

module.exports = mongoose.model('BusSeat', busSeatSchema);
