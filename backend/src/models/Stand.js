const mongoose = require('mongoose');

const standSchema = new mongoose.Schema(
  {
    adda: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Adda',
      required: true,
      index: true,
    },
    name: {
      type: String,
      required: [true, 'Stand name is required'],
      trim: true,
      maxlength: 120,
    },
    code: {
      type: String,
      required: [true, 'Stand code is required'],
      uppercase: true,
      trim: true,
    },
    location: {
      type: String,
      default: '',
      trim: true,
    },
    description: {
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
    createdBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      default: null,
    },
  },
  { timestamps: true }
);

standSchema.index({ adda: 1, code: 1 }, { unique: true });

module.exports = mongoose.model('Stand', standSchema);
