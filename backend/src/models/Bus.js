const mongoose = require('mongoose');

const busSchema = new mongoose.Schema(
  {
    company: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'BusCompany',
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
    ownerDriver: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
      index: true,
    },
    name: {
      type: String,
      required: true,
      trim: true,
    },
    registrationNumber: {
      type: String,
      required: true,
      unique: true,
      uppercase: true,
      trim: true,
    },
    busType: {
      type: String,
      enum: ['Sleeper', 'Luxury', 'Standard', 'Executive', 'Hiace', 'Van', 'Coaster'],
      required: true,
      index: true,
    },
    vehicleModel: {
      type: String,
      default: '',
      trim: true,
    },
    approvalStatus: {
      type: String,
      enum: ['approved', 'pending', 'rejected'],
      default: 'approved',
      index: true,
    },
    approvedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
    },
    rejectionReason: {
      type: String,
      default: '',
      trim: true,
    },
    layoutType: {
      type: String,
      enum: ['sleeper_2x1', 'standard_2x2', 'luxury_2x1'],
      default: 'standard_2x2',
    },
    totalSeats: {
      type: Number,
      required: true,
      min: 10,
      max: 65,
    },
    amenities: [
      {
        type: String,
        trim: true,
      },
    ],
    images: [
      {
        type: String,
      },
    ],
    primaryImage: {
      type: String,
      default: '',
    },
    description: {
      type: String,
      default: '',
    },
    cancellationPolicy: {
      type: String,
      default:
        'Free cancellation up to 12 hours before departure. 50% refund between 12 and 4 hours before departure. No refund within 4 hours of departure.',
    },
    rating: {
      type: Number,
      default: 4.6,
      min: 0,
      max: 5,
    },
    reviewCount: {
      type: Number,
      default: 0,
    },
    isDemo: {
      type: Boolean,
      default: true,
    },
    isActive: {
      type: Boolean,
      default: true,
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Bus', busSchema);
