const mongoose = require('mongoose');

const PKT_OFFSET_MS = 5 * 60 * 60 * 1000; // Asia/Karachi UTC+05:00

function toPktDateKey(dateInput = new Date()) {
  const d = dateInput instanceof Date ? dateInput : new Date(dateInput);
  if (Number.isNaN(d.getTime())) {
    return toPktDateKey(new Date());
  }
  const pkt = new Date(d.getTime() + PKT_OFFSET_MS);
  return pkt.toISOString().slice(0, 10);
}

function toPktMonthKey(dateInput = new Date()) {
  return toPktDateKey(dateInput).slice(0, 7);
}

function pktDayRange(dateKeyInput) {
  const dateKey = (dateKeyInput && String(dateKeyInput).trim()) || toPktDateKey();
  const start = new Date(`${dateKey}T00:00:00.000+05:00`);
  if (Number.isNaN(start.getTime())) {
    return pktDayRange(toPktDateKey());
  }
  const end = new Date(start.getTime() + 24 * 60 * 60 * 1000 - 1);
  return { $gte: start, $lte: end, dateKey };
}

function getDateBounds(dateFilter, explicitDate, startDate, endDate) {
  if (startDate || endDate) {
    const start = startDate ? new Date(`${startDate}T00:00:00.000+05:00`) : new Date(0);
    const end = endDate ? new Date(`${endDate}T23:59:59.999+05:00`) : new Date();
    if (!Number.isNaN(start.getTime()) && !Number.isNaN(end.getTime())) {
      return { $gte: start, $lte: end };
    }
  }
  if (explicitDate) {
    const { $gte, $lte } = pktDayRange(explicitDate);
    return { $gte, $lte };
  }
  if (dateFilter === 'today') {
    const { $gte, $lte } = pktDayRange(toPktDateKey());
    return { $gte, $lte };
  }
  if (dateFilter === 'week') {
    const { $lte } = pktDayRange(toPktDateKey());
    const start = new Date($lte.getTime() - 7 * 24 * 60 * 60 * 1000 + 1);
    return { $gte: start, $lte };
  }
  if (dateFilter === 'month') {
    const monthKey = toPktMonthKey();
    const start = new Date(`${monthKey}-01T00:00:00.000+05:00`);
    const { $lte } = pktDayRange(toPktDateKey());
    return { $gte: start, $lte };
  }
  if (dateFilter === 'year') {
    const year = toPktDateKey().slice(0, 4);
    const start = new Date(`${year}-01-01T00:00:00.000+05:00`);
    const { $lte } = pktDayRange(toPktDateKey());
    return { $gte: start, $lte };
  }
  return null;
}

function isValidObjectId(id) {
  return Boolean(id) && mongoose.Types.ObjectId.isValid(String(id));
}

function generateAddaCode(name, city) {
  const cleanCity = String(city || name || 'ADD')
    .replace(/[^A-Za-z]/g, '')
    .toUpperCase()
    .slice(0, 3)
    .padEnd(3, 'X');
  const num = Math.floor(100 + Math.random() * 900);
  return `${cleanCity}-${num}`;
}

module.exports = {
  PKT_OFFSET_MS,
  toPktDateKey,
  toPktMonthKey,
  pktDayRange,
  getDateBounds,
  isValidObjectId,
  generateAddaCode,
};
