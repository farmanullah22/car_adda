const { body } = require('express-validator');

const createBusBookingValidator = [
  body('scheduleId').isMongoId().withMessage('Valid bus schedule ID is required'),
  body('seatIds').isArray({ min: 1 }).withMessage('Select at least one seat'),
  body('seatIds.*').isMongoId().withMessage('Invalid seat ID'),
  body('passengers').isArray({ min: 1 }).withMessage('Passenger details are required'),
  body('passengers.*.name').trim().notEmpty().withMessage('Passenger name is required'),
  body('passengers.*.age').isInt({ min: 1, max: 120 }).withMessage('Valid passenger age is required'),
  body('passengers.*.gender').isIn(['Male', 'Female', 'Other']).withMessage('Valid passenger gender is required'),
  body('contactName').trim().notEmpty().withMessage('Contact name is required'),
  body('contactPhone').trim().notEmpty().withMessage('Contact phone is required'),
  body('contactEmail').isEmail().normalizeEmail().withMessage('Valid contact email is required'),
  body('paymentMethod')
    .optional()
    .isIn(['cash_counter', 'card', 'easypaisa', 'jazzcash'])
    .withMessage('Invalid payment method'),
];

const createCarBookingValidator = [
  body('carId').isMongoId().withMessage('Valid car ID is required'),
  body('pickupLocation').trim().notEmpty().withMessage('Pickup location is required'),
  body('destination').trim().notEmpty().withMessage('Destination is required'),
  body('pickupDate').isISO8601().withMessage('Valid pickup date is required'),
  body('pickupTime').trim().notEmpty().withMessage('Pickup time is required'),
  body('returnDate').optional().isISO8601().withMessage('Valid return date is required'),
  body('withDriver').isBoolean().withMessage('withDriver must be a boolean'),
  body('customerDetails.fullName').trim().notEmpty().withMessage('Customer full name is required'),
  body('customerDetails.phone').trim().notEmpty().withMessage('Customer phone is required'),
  body('customerDetails.email').isEmail().normalizeEmail().withMessage('Valid customer email is required'),
  body('paymentMethod')
    .optional()
    .isIn(['cash_counter', 'card', 'easypaisa', 'jazzcash'])
    .withMessage('Invalid payment method'),
];

module.exports = {
  createBusBookingValidator,
  createCarBookingValidator,
};
