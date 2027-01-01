const mongoose = require('mongoose');

const carSchema = new mongoose.Schema(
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
    name: {
      type: String,
      required: true,
      trim: true,
    },
    brand: {
      type: String,
      required: true,
      trim: true,
    },
    model: {
      type: String,
      required: true,
      trim: true,
    },
    year: {
      type: Number,
      required: true,
    },
    registrationNumber: {
      type: String,
      required: true,
      unique: true,
      uppercase: true,
      trim: true,
    },
    category: {
      type: String,
      enum: ['Economy', 'Sedan', 'SUV', 'Luxury', 'Family'],
      required: true,
      index: true,
    },
    transmission: {
      type: String,
      enum: ['Automatic', 'Manual'],
      required: true,
    },
    fuelType: {
      type: String,
      enum: ['Petrol', 'Hybrid', 'Diesel', 'Electric'],
      required: true,
    },
    passengerCapacity: {
      type: Number,
      required: true,
      min: 2,
      max: 12,
    },
    luggageCapacity: {
      type: Number,
      default: 2,
    },
    acAvailable: {
      type: Boolean,
      default: true,
    },
    pricePerDayPkr: {
      type: Number,
      required: true,
      min: 500,
    },
    driverAvailable: {
      type: Boolean,
      default: true,
    },
    selfDriveEligible: {
      type: Boolean,
      default: true,
    },
    driverFeePerDayPkr: {
      type: Number,
      default: 2500,
    },
    city: {
      type: String,
      required: true,
      trim: true,
      index: true,
    },
    images: [
      {
        type: String,
      },
    ],
    primaryImage: {
      type: String,
      default: '',
    },
    includedServices: [
      {
        type: String,
      },
    ],
    specs: {
      engine: String,
      mileage: String,
      color: String,
      doors: Number,
    },
    termsAndConditions: {
      type: String,
      default:
        'Valid CNIC and driving license required for self-drive rentals. Fuel and toll taxes are borne by the renter unless specified. 24-hour cancellation available prior to pickup.',
    },
    rating: {
      type: Number,
      default: 4.7,
      min: 0,
      max: 5,
    },
    reviewCount: {
      type: Number,
      default: 0,
    },
    isFeatured: {
      type: Boolean,
      default: false,
    },
    isDemo: {
      type: Boolean,
      default: true,
    },
    isAvailable: {
      type: Boolean,
      default: true,
      index: true,
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Car', carSchema);
