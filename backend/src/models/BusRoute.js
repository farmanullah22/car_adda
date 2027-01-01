const mongoose = require('mongoose');

const busRouteSchema = new mongoose.Schema(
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
    originCity: {
      type: String,
      required: true,
      trim: true,
      index: true,
    },
    destinationCity: {
      type: String,
      required: true,
      trim: true,
      index: true,
    },
    originTerminal: {
      type: String,
      required: true,
      trim: true,
    },
    destinationTerminal: {
      type: String,
      required: true,
      trim: true,
    },
    distanceKm: {
      type: Number,
      required: true,
      min: 1,
    },
    estimatedDurationMinutes: {
      type: Number,
      required: true,
      min: 15,
    },
    stops: [
      {
        city: String,
        terminal: String,
        stopMinutes: Number,
      },
    ],
    originCoords: {
      lat: Number,
      lng: Number,
    },
    destinationCoords: {
      lat: Number,
      lng: Number,
    },
    isActive: {
      type: Boolean,
      default: true,
    },
  },
  { timestamps: true }
);

busRouteSchema.index({ adda: 1, originCity: 1, destinationCity: 1 }, { unique: true });

module.exports = mongoose.model('BusRoute', busRouteSchema);
