const mongoose = require('mongoose');

const busScheduleSchema = new mongoose.Schema(
  {
    bus: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Bus',
      required: true,
      index: true,
    },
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
    route: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'BusRoute',
      required: true,
      index: true,
    },
    driver: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
      index: true,
    },
    monshi: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
    },
    queueNumber: {
      type: Number,
      default: 1,
    },
    queueDateKey: {
      type: String,
      default: () => new Date(Date.now() + 5 * 3600 * 1000).toISOString().slice(0, 10),
      index: true,
    },
    addaCommissionPkr: {
      type: Number,
      default: 300,
    },
    notes: {
      type: String,
      default: '',
      trim: true,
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
