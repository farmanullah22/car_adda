const mongoose = require('mongoose');

const paymentSchema = new mongoose.Schema(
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
    user: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    bookingModel: {
      type: String,
      enum: ['BusBooking', 'CarBooking'],
      required: true,
    },
    bookingId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      refPath: 'bookingModel',
      index: true,
    },
    bookingCode: {
      type: String,
      required: true,
    },
    method: {
      type: String,
      enum: ['cash_counter', 'card', 'easypaisa', 'jazzcash'],
      required: true,
    },
    amountPkr: {
      type: Number,
      required: true,
      min: 0,
    },
    currency: {
      type: String,
      default: 'PKR',
    },
    status: {
      type: String,
      enum: ['pending_counter', 'awaiting_gateway', 'paid', 'failed', 'refund_pending', 'refunded'],
      default: 'pending_counter',
      index: true,
    },
    transactionRef: {
      type: String,
      required: true,
      unique: true,
    },
    gatewayMessage: {
      type: String,
      default: '',
    },
    metadata: {
      type: mongoose.Schema.Types.Mixed,
      default: {},
    },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Payment', paymentSchema);
