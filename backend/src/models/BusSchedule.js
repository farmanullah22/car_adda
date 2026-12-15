const mongoose = require('mongoose');

const busScheduleSchema = new mongoose.Schema(
  {
    bus: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Bus',
      required: true,
      index: true,
    },
    route: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'BusRoute',
      required: true,
      index: true,
    },
    departureTime: {
      type: Date,
      required: true,
      index: true,
    },
    arrivalTime: {
      type: Date,
      required: true,
    },
    basePricePkr: {
      type: Number,
      required: true,
      min: 100,
    },
    sleeperUpperMultiplier: {
      type: Number,
      default: 1.0,
    },
    sleeperDoubleMultiplier: {
      type: Number,
      default: 1.85,
    },
    taxRate: {
      type: Number,
      default: 0.05,
    },
    serviceChargePkr: {
      type: Number,
      default: 150,
    },
    boardingPoints: [
      {
        name: String,
        timeLabel: String,
      },
    ],
    droppingPoints: [
      {
        name: String,
        timeLabel: String,
      },
    ],
    status: {
      type: String,
      enum: ['scheduled', 'boarding', 'departed', 'completed', 'cancelled'],
      default: 'scheduled',
      index: true,
    },
    isFeatured: {
      type: Boolean,
      default: false,
    },
  },
  { timestamps: true }
);

busScheduleSchema.index({ route: 1, departureTime: 1, status: 1 });

module.exports = mongoose.model('BusSchedule', busScheduleSchema);
