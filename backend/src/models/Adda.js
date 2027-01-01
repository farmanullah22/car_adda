const mongoose = require('mongoose');

const addaSchema = new mongoose.Schema(
  {
    name: {
      type: String,
      required: [true, 'Adda name is required'],
      trim: true,
      maxlength: 120,
    },
    code: {
      type: String,
      required: true,
      unique: true,
      uppercase: true,
      trim: true,
      index: true,
    },
    location: {
      type: String,
      default: '',
      trim: true,
    },
    city: {
      type: String,
      required: true,
      trim: true,
      index: true,
    },
    contactNumber: {
      type: String,
      default: '',
      trim: true,
    },
    address: {
      type: String,
      default: '',
      trim: true,
    },
    status: {
      type: String,
      enum: ['active', 'inactive'],
      default: 'active',
      index: true,
    },
    currency: {
      type: String,
      default: 'PKR',
      trim: true,
    },
    registrationDate: {
      type: Date,
      default: Date.now,
    },
    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
    },
  },
  { timestamps: true }
);

addaSchema.index({ name: 'text', city: 'text', code: 'text' });

module.exports = mongoose.model('Adda', addaSchema);
