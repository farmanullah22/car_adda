const crypto = require('crypto');

function generateBookingCode(prefix = 'CA') {
  const datePart = new Date().toISOString().slice(2, 10).replace(/-/g, '');
  const randomPart = crypto.randomBytes(3).toString('hex').toUpperCase();
  return `${prefix}-${datePart}-${randomPart}`;
}

function generateOtpCode() {
  return String(Math.floor(100000 + Math.random() * 900000));
}

function calculateBusTotals({ seats, returnSeats = [], taxRate = 0.05, serviceChargePkr = 150 }) {
  const outboundSubtotal = seats.reduce((sum, s) => sum + Number(s.pricePkr || 0), 0);
  const returnSubtotal = returnSeats.reduce((sum, s) => sum + Number(s.pricePkr || 0), 0);
  const subtotalPkr = Math.round(outboundSubtotal + returnSubtotal);
  const taxPkr = Math.round(subtotalPkr * Number(taxRate));
  const totalServiceCharge = returnSeats.length > 0 ? serviceChargePkr * 2 : serviceChargePkr;
  const totalPkr = subtotalPkr + taxPkr + totalServiceCharge;
  return {
    subtotalPkr,
    taxPkr,
    serviceChargePkr: totalServiceCharge,
    totalPkr,
  };
}

function calculateCarTotals({
  pricePerDayPkr,
  driverFeePerDayPkr = 0,
  withDriver = false,
  pickupDate,
  returnDate,
  taxRate = 0.05,
  serviceChargePkr = 250,
}) {
  const start = new Date(pickupDate);
  const end = returnDate ? new Date(returnDate) : new Date(pickupDate);
  const diffMs = end.getTime() - start.getTime();
  const daysCount = Math.max(1, Math.ceil(diffMs / (1000 * 60 * 60 * 24)) || 1);

  const basePricePkr = Math.round(Number(pricePerDayPkr) * daysCount);
  const driverFeePkr = withDriver ? Math.round(Number(driverFeePerDayPkr) * daysCount) : 0;
  const taxable = basePricePkr + driverFeePkr;
  const taxPkr = Math.round(taxable * taxRate);
  const totalPkr = taxable + taxPkr + serviceChargePkr;

  return {
    daysCount,
    basePricePkr,
    driverFeePkr,
    taxPkr,
    serviceChargePkr,
    totalPkr,
  };
}

module.exports = {
  generateBookingCode,
  generateOtpCode,
  calculateBusTotals,
  calculateCarTotals,
};
