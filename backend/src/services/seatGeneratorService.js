const BusSeat = require('../models/BusSeat');

function buildSeatLayoutForSchedule(schedule, bus) {
  const seats = [];
  const basePrice = Number(schedule.basePricePkr);
  const upperMult = Number(schedule.sleeperUpperMultiplier || 1.0);
  const doubleMult = Number(schedule.sleeperDoubleMultiplier || 1.85);

  if (bus.layoutType === 'sleeper_2x1' || bus.busType === 'Sleeper') {
    const decks = ['lower', 'upper'];
    const rowsPerDeck = Math.max(4, Math.ceil(bus.totalSeats / 6));
    let count = 0;

    for (const deck of decks) {
      const deckPrefix = deck === 'lower' ? 'L' : 'U';
      const deckFactor = deck === 'upper' ? upperMult : 1.0;

      for (let row = 1; row <= rowsPerDeck && count < bus.totalSeats; row += 1) {
        seats.push({
          schedule: schedule._id,
          seatNumber: `${deckPrefix}${row}S`,
          deck,
          seatType: 'single_sleeper',
          row,
          column: 1,
          pricePkr: Math.round(basePrice * deckFactor),
          status: 'available',
        });
        count += 1;

        if (count < bus.totalSeats) {
          seats.push({
            schedule: schedule._id,
            seatNumber: `${deckPrefix}${row}D`,
            deck,
            seatType: 'double_sleeper',
            row,
            column: 2,
            pricePkr: Math.round(basePrice * deckFactor * doubleMult),
            status: 'available',
          });
          count += 1;
        }
      }
    }
    return seats;
  }

  const columns = bus.layoutType === 'luxury_2x1' ? ['A', 'B', 'C'] : ['A', 'B', 'C', 'D'];
  const totalRows = Math.ceil(bus.totalSeats / columns.length);
  let created = 0;

  for (let row = 1; row <= totalRows; row += 1) {
    for (let colIdx = 0; colIdx < columns.length && created < bus.totalSeats; colIdx += 1) {
      const colLabel = columns[colIdx];
      const isWindow = colIdx === 0 || colIdx === columns.length - 1;
      seats.push({
        schedule: schedule._id,
        seatNumber: `${row}${colLabel}`,
        deck: 'lower',
        seatType: isWindow ? 'window' : 'aisle',
        row,
        column: colIdx + 1,
        pricePkr: basePrice,
        status: 'available',
      });
      created += 1;
    }
  }

  return seats;
}

async function ensureSeatsForSchedule(schedule, bus) {
  const existingCount = await BusSeat.countDocuments({ schedule: schedule._id });
  if (existingCount > 0) {
    return existingCount;
  }
  const seatDocs = buildSeatLayoutForSchedule(schedule, bus);
  if (seatDocs.length > 0) {
    await BusSeat.insertMany(seatDocs);
  }
  return seatDocs.length;
}

module.exports = {
  buildSeatLayoutForSchedule,
  ensureSeatsForSchedule,
};
