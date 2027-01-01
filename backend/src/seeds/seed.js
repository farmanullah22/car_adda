const mongoose = require('mongoose');
const env = require('../config/env');
const { connectDB } = require('../config/db');
const Adda = require('../models/Adda');
const Stand = require('../models/Stand');
const User = require('../models/User');
const BusCompany = require('../models/BusCompany');
const Bus = require('../models/Bus');
const BusRoute = require('../models/BusRoute');
const BusSchedule = require('../models/BusSchedule');
const BusSeat = require('../models/BusSeat');
const Car = require('../models/Car');
const CarBooking = require('../models/CarBooking');
const Review = require('../models/Review');
const Notification = require('../models/Notification');
const BusBooking = require('../models/BusBooking');
const Payment = require('../models/Payment');
const TripExpense = require('../models/TripExpense');
const ChatMessage = require('../models/ChatMessage');
const ActivityLog = require('../models/ActivityLog');
const DailyClosing = require('../models/DailyClosing');
const TripSettlement = require('../models/TripSettlement');
const { ensureSeatsForSchedule } = require('../services/seatGeneratorService');
const { generateBookingCode } = require('../utils/bookingUtils');
const { toPktDateKey } = require('../utils/pkDateUtils');

function futureDate(daysAhead, hour, minute = 0) {
  const d = new Date();
  d.setUTCHours(0, 0, 0, 0);
  d.setUTCDate(d.getUTCDate() + daysAhead);
  d.setUTCHours(hour, minute, 0, 0);
  return d;
}

async function seedDatabase({ clearExisting = false } = {}) {
  if (clearExisting) {
    await Promise.all([
      Adda.deleteMany({}),
      Stand.deleteMany({}),
      User.deleteMany({}),
      BusCompany.deleteMany({}),
      Bus.deleteMany({}),
      BusRoute.deleteMany({}),
      BusSchedule.deleteMany({}),
      BusSeat.deleteMany({}),
      Car.deleteMany({}),
      Review.deleteMany({}),
      Notification.deleteMany({}),
      BusBooking.deleteMany({}),
      CarBooking.deleteMany({}),
      Payment.deleteMany({}),
      TripExpense.deleteMany({}),
      ChatMessage.deleteMany({}),
      ActivityLog.deleteMany({}),
      DailyClosing.deleteMany({}),
      TripSettlement.deleteMany({}),
    ]);
  }

  // Drop old single-Adda route unique index if migrating an existing database
  try {
    await BusRoute.collection.dropIndex('originCity_1_destinationCity_1');
  } catch {
    // Index may not exist
  }

  // 1. Addas & Bus Stands
  const mardanAdda = await Adda.findOneAndUpdate(
    { code: 'MRD-001' },
    {
      $setOnInsert: {
        name: 'Mardan General Adda',
        code: 'MRD-001',
        location: 'Chamn / Nowshera Road, Mardan',
        city: 'Mardan',
        contactNumber: '+92-937-111-673',
        address: 'Main General Bus Stand, Charsadda Chowk, Mardan',
        status: 'active',
        currency: 'PKR',
      },
    },
    { upsert: true, new: true }
  );

  const peshawarAdda = await Adda.findOneAndUpdate(
    { code: 'PSH-002' },
    {
      $setOnInsert: {
        name: 'Peshawar Ring Road Adda',
        code: 'PSH-002',
        location: 'Ring Road Terminal, Peshawar',
        city: 'Peshawar',
        contactNumber: '+92-91-555-8820',
        address: 'Ring Road Motorway Link, Peshawar',
        status: 'active',
        currency: 'PKR',
      },
    },
    { upsert: true, new: true }
  );

  const standMrd1 = await Stand.findOneAndUpdate(
    { adda: mardanAdda._id, code: 'MRD-S1' },
    {
      $setOnInsert: {
        adda: mardanAdda._id,
        name: 'Peshawar & Islamabad Gate',
        code: 'MRD-S1',
        location: 'Bay 1–8, Mardan Adda',
        description: 'Motorway coaches & executive vans for Peshawar, Islamabad & Lahore',
        status: 'active',
      },
    },
    { upsert: true, new: true }
  );

  const standMrd2 = await Stand.findOneAndUpdate(
    { adda: mardanAdda._id, code: 'MRD-S2' },
    {
      $setOnInsert: {
        adda: mardanAdda._id,
        name: 'Swat & Malakand Stand',
        code: 'MRD-S2',
        location: 'Bay 9–14, Mardan Adda',
        description: 'Northern corridor buses, coasters & Hiace vans for Swat and Dir',
        status: 'active',
      },
    },
    { upsert: true, new: true }
  );

  const standPsh1 = await Stand.findOneAndUpdate(
    { adda: peshawarAdda._id, code: 'PSH-S1' },
    {
      $setOnInsert: {
        adda: peshawarAdda._id,
        name: 'Motorway Express Stand',
        code: 'PSH-S1',
        location: 'Terminal A, Ring Road Peshawar',
        description: 'M-1 express departure bays',
        status: 'active',
      },
    },
    { upsert: true, new: true }
  );

  // 2. Demo & Staff Accounts
  const superAdminPass = await User.hashPassword('SuperAdmin@12345');
  const customerPass = await User.hashPassword('Demo@12345');
  const adminPass = await User.hashPassword('Admin@12345');
  const managerPass = await User.hashPassword('Manager@12345');
  const monshiPass = await User.hashPassword('Monshi@12345');
  const driverPass = await User.hashPassword('Driver@12345');

  const superAdminUser = await User.findOneAndUpdate(
    { email: 'superadmin@mardanadda.pk' },
    {
      $setOnInsert: {
        fullName: 'سپر ایڈمن • مرکزی نظام',
        email: 'superadmin@mardanadda.pk',
        phone: '+923000000001',
        passwordHash: superAdminPass,
        role: 'super_admin',
        approvalStatus: 'approved',
        city: 'Mardan',
      },
    },
    { upsert: true, new: true }
  );

  const managerUser = await User.findOneAndUpdate(
    { email: 'manager@mardanadda.pk' },
    {
      $setOnInsert: {
        fullName: 'حاجی فارمان اللہ (منیجر)',
        email: 'manager@mardanadda.pk',
        phone: '+923009876543',
        passwordHash: managerPass,
        role: 'manager',
        adda: mardanAdda._id,
        approvalStatus: 'approved',
        city: 'Mardan',
      },
    },
    { upsert: true, new: true }
  );

  const monshiUser = await User.findOneAndUpdate(
    { email: 'monshi@mardanadda.pk' },
    {
      $setOnInsert: {
        fullName: 'بلال احمد (منشی)',
        email: 'monshi@mardanadda.pk',
        phone: '+923011122334',
        passwordHash: monshiPass,
        role: 'monshi',
        adda: mardanAdda._id,
        stand: standMrd1._id,
        approvalStatus: 'approved',
        city: 'Mardan',
      },
    },
    { upsert: true, new: true }
  );

  const driverUser = await User.findOneAndUpdate(
    { email: 'driver@mardanadda.pk' },
    {
      $setOnInsert: {
        fullName: 'گل رحمان (ڈرائیور)',
        email: 'driver@mardanadda.pk',
        phone: '+923025566778',
        passwordHash: driverPass,
        role: 'driver',
        adda: mardanAdda._id,
        stand: standMrd1._id,
        approvalStatus: 'approved',
        city: 'Mardan',
        licenseNumber: 'KPK-MRD-77421',
        assignedVehicle: 'PES-SLP-2026',
      },
    },
    { upsert: true, new: true }
  );

  const driverUser2 = await User.findOneAndUpdate(
    { email: 'driver2@mardanadda.pk' },
    {
      $setOnInsert: {
        fullName: 'کامران خان (ڈرائیور)',
        email: 'driver2@mardanadda.pk',
        phone: '+923034455667',
        passwordHash: driverPass,
        role: 'driver',
        adda: mardanAdda._id,
        stand: standMrd2._id,
        approvalStatus: 'approved',
        city: 'Mardan',
        licenseNumber: 'KPK-MRD-88109',
        assignedVehicle: 'SWT-STD-5510',
      },
    },
    { upsert: true, new: true }
  );

  // Second Adda staff for Multi-Adda isolation & Super Admin analytics
  const manager2User = await User.findOneAndUpdate(
    { email: 'manager2@peshawaradda.pk' },
    {
      $setOnInsert: {
        fullName: 'Tariq Afridi (Manager PSH)',
        email: 'manager2@peshawaradda.pk',
        phone: '+923041112233',
        passwordHash: managerPass,
        role: 'manager',
        adda: peshawarAdda._id,
        approvalStatus: 'approved',
        city: 'Peshawar',
      },
    },
    { upsert: true, new: true }
  );

  const monshi2User = await User.findOneAndUpdate(
    { email: 'monshi2@peshawaradda.pk' },
    {
      $setOnInsert: {
        fullName: 'Usman Shinwari (Monshi PSH)',
        email: 'monshi2@peshawaradda.pk',
        phone: '+923042223344',
        passwordHash: monshiPass,
        role: 'monshi',
        adda: peshawarAdda._id,
        stand: standPsh1._id,
        approvalStatus: 'approved',
        city: 'Peshawar',
      },
    },
    { upsert: true, new: true }
  );

  const driver3User = await User.findOneAndUpdate(
    { email: 'driver3@peshawaradda.pk' },
    {
      $setOnInsert: {
        fullName: 'Sheraz Khan (Driver PSH)',
        email: 'driver3@peshawaradda.pk',
        phone: '+923043334455',
        passwordHash: driverPass,
        role: 'driver',
        adda: peshawarAdda._id,
        stand: standPsh1._id,
        approvalStatus: 'approved',
        city: 'Peshawar',
        licenseNumber: 'KPK-PSH-55210',
        assignedVehicle: 'PSH-EXP-9090',
      },
    },
    { upsert: true, new: true }
  );

  // One pending driver registration in Mardan Adda for realistic approval workflow showcase
  const pendingDriver = await User.findOneAndUpdate(
    { email: 'pending.driver@mardanadda.pk' },
    {
      $setOnInsert: {
        fullName: 'سعید اللہ (زیرِ منظوری ڈرائیور)',
        email: 'pending.driver@mardanadda.pk',
        phone: '+923098877661',
        passwordHash: driverPass,
        role: 'driver',
        adda: mardanAdda._id,
        stand: standMrd1._id,
        approvalStatus: 'pending',
        isVerified: false,
        city: 'Mardan',
        licenseNumber: 'KPK-MRD-99102',
        assignedVehicle: 'MRD-NEW-2026',
      },
    },
    { upsert: true, new: true }
  );

  // Backfill existing seeded accounts if migrating from v1
  await Promise.all([
    User.updateMany(
      { _id: managerUser._id, adda: null },
      { $set: { adda: mardanAdda._id, approvalStatus: 'approved' } }
    ),
    User.updateMany(
      { _id: monshiUser._id, adda: null },
      { $set: { adda: mardanAdda._id, stand: standMrd1._id, approvalStatus: 'approved' } }
    ),
    User.updateMany(
      { _id: driverUser._id, adda: null },
      { $set: { adda: mardanAdda._id, stand: standMrd1._id, approvalStatus: 'approved' } }
    ),
    User.updateMany(
      { _id: driverUser2._id, adda: null },
      { $set: { adda: mardanAdda._id, stand: standMrd2._id, approvalStatus: 'approved' } }
    ),
  ]);

  const demoCustomer = await User.findOneAndUpdate(
    { email: 'demo@caradda.pk' },
    {
      $setOnInsert: {
        fullName: 'Farman Khan (Demo)',
        email: 'demo@caradda.pk',
        phone: '+923001234567',
        passwordHash: customerPass,
        role: 'customer',
        city: 'Peshawar',
        savedPaymentMethods: [
          { type: 'cash_counter', label: 'Cash on Counter / Pickup', maskedIdentifier: 'Pay in PKR', isDefault: true },
        ],
      },
    },
    { upsert: true, new: true }
  );

  await User.findOneAndUpdate(
    { email: 'admin@caradda.pk' },
    {
      $setOnInsert: {
        fullName: 'Mardan Adda Admin (Demo)',
        email: 'admin@caradda.pk',
        phone: '+923009876544',
        passwordHash: adminPass,
        role: 'admin',
        approvalStatus: 'approved',
        city: 'Mardan',
      },
    },
    { upsert: true, new: true }
  );

  // 3. Bus Companies
  const companyData = [
    {
      name: 'Royal Karakoram Coaches (Demo)',
      code: 'RKC',
      description: 'Premium long-distance sleeper & executive highway fleet.',
      contactPhone: '+92-51-111-752-752',
      contactEmail: 'support@royalkarakoram.demo.pk',
      headquartersCity: 'Islamabad',
      rating: 4.8,
      isDemo: true,
    },
    {
      name: 'Indus Executive Express (Demo)',
      code: 'IEE',
      description: 'Punctual motorway coaches connecting Peshawar, Islamabad, and Lahore.',
      contactPhone: '+92-42-111-433-433',
      contactEmail: 'care@indusexpress.demo.pk',
      headquartersCity: 'Lahore',
      rating: 4.7,
      isDemo: true,
    },
    {
      name: 'Khyber Horizon Sleeper (Demo)',
      code: 'KHS',
      description: 'Overnight luxury sleeper berths with onboard dining and blankets.',
      contactPhone: '+92-91-111-547-547',
      contactEmail: 'hello@khyberhorizon.demo.pk',
      headquartersCity: 'Peshawar',
      rating: 4.9,
      isDemo: true,
    },
    {
      name: 'Swat Alpine Transit (Demo)',
      code: 'SAT',
      description: 'Comfortable mountain-ready coaches for Swat & northern corridors.',
      contactPhone: '+92-946-111-728',
      contactEmail: 'info@swatalpine.demo.pk',
      headquartersCity: 'Mingora',
      rating: 4.6,
      isDemo: true,
    },
  ];

  const companies = {};
  for (const c of companyData) {
    const doc = await BusCompany.findOneAndUpdate({ code: c.code }, { $setOnInsert: c }, { upsert: true, new: true });
    companies[c.code] = doc;
  }

  // 4. Buses & Registered Vehicles across Addas
  const busSpecs = [
    {
      company: companies.KHS._id,
      adda: mardanAdda._id,
      stand: standMrd1._id,
      ownerDriver: driverUser._id,
      name: 'Karakoram Night Sleeper 700',
      registrationNumber: 'PES-SLP-2026',
      busType: 'Sleeper',
      vehicleModel: 'Yutong Master 2025',
      layoutType: 'sleeper_2x1',
      totalSeats: 24,
      amenities: ['Wi-Fi', 'AC', 'Charging', 'Blanket', 'Food', 'Entertainment'],
      primaryImage: 'asset:sleeper_bus',
      images: ['asset:sleeper_bus', 'asset:luxury_coach'],
      description: 'Full-flat upper & lower sleeper berths with privacy curtains and onboard refreshments.',
      rating: 4.9,
      reviewCount: 2,
      approvalStatus: 'approved',
    },
    {
      company: companies.RKC._id,
      adda: mardanAdda._id,
      stand: standMrd1._id,
      name: 'Royal Business Class Cruiser',
      registrationNumber: 'ISB-LUX-4012',
      busType: 'Luxury',
      vehicleModel: 'Daewoo BH120',
      layoutType: 'luxury_2x1',
      totalSeats: 30,
      amenities: ['Wi-Fi', 'AC', 'Charging', 'Food', 'Entertainment'],
      primaryImage: 'asset:luxury_coach',
      images: ['asset:luxury_coach', 'asset:sleeper_bus'],
      description: '2x1 wide leather recliners with calf support and high-speed 4G Wi-Fi.',
      rating: 4.8,
      reviewCount: 1,
      approvalStatus: 'approved',
    },
    {
      company: companies.IEE._id,
      adda: mardanAdda._id,
      stand: standMrd1._id,
      name: 'Indus Executive Motorway Liner',
      registrationNumber: 'LHR-EXC-8820',
      busType: 'Executive',
      vehicleModel: 'Higer V90',
      layoutType: 'luxury_2x1',
      totalSeats: 33,
      amenities: ['Wi-Fi', 'AC', 'Charging', 'Food'],
      primaryImage: 'asset:luxury_coach',
      images: ['asset:luxury_coach', 'asset:standard_bus'],
      description: 'Business-oriented M-1/M-2 express coach.',
      rating: 4.7,
      reviewCount: 1,
      approvalStatus: 'approved',
    },
    {
      company: companies.SAT._id,
      adda: mardanAdda._id,
      stand: standMrd2._id,
      ownerDriver: driverUser2._id,
      name: 'Swat Valley Express Standard',
      registrationNumber: 'SWT-STD-5510',
      busType: 'Standard',
      vehicleModel: 'Toyota Coaster 2024',
      layoutType: 'standard_2x2',
      totalSeats: 40,
      amenities: ['AC', 'Charging', 'Wi-Fi'],
      primaryImage: 'asset:standard_bus',
      images: ['asset:standard_bus'],
      description: 'Reliable climate-controlled intercity coach for Swat & northern routes.',
      rating: 4.5,
      reviewCount: 1,
      approvalStatus: 'approved',
    },
    {
      company: companies.IEE._id,
      adda: peshawarAdda._id,
      stand: standPsh1._id,
      ownerDriver: driver3User._id,
      name: 'Peshawar Motorway Flyer',
      registrationNumber: 'PSH-EXP-9090',
      busType: 'Executive',
      vehicleModel: 'Yutong ZK6122',
      layoutType: 'luxury_2x1',
      totalSeats: 33,
      amenities: ['Wi-Fi', 'AC', 'Charging'],
      primaryImage: 'asset:luxury_coach',
      images: ['asset:luxury_coach'],
      description: 'Direct M-1 express liner from Peshawar Ring Road.',
      rating: 4.8,
      reviewCount: 1,
      approvalStatus: 'approved',
    },
    {
      company: companies.SAT._id,
      adda: mardanAdda._id,
      stand: standMrd1._id,
      ownerDriver: pendingDriver._id,
      name: 'Mardan Grand Hiace Cabin',
      registrationNumber: 'MRD-NEW-2026',
      busType: 'Hiace',
      vehicleModel: 'Toyota Hiace 2025',
      layoutType: 'standard_2x2',
      totalSeats: 16,
      amenities: ['AC'],
      primaryImage: 'asset:standard_bus',
      images: ['asset:standard_bus'],
      description: 'Pending driver vehicle submission awaiting approval.',
      approvalStatus: 'pending',
    },
  ];

  const buses = [];
  for (const b of busSpecs) {
    const doc = await Bus.findOneAndUpdate(
      { registrationNumber: b.registrationNumber },
      { $setOnInsert: b },
      { upsert: true, new: true }
    );
    buses.push(doc);
  }

  // 5. Routes scoped by Adda
  const routeSpecs = [
    {
      adda: mardanAdda._id,
      stand: standMrd1._id,
      originCity: 'Mardan',
      destinationCity: 'Peshawar',
      originTerminal: 'Mardan General Bus Adda',
      destinationTerminal: 'Peshawar Ring Road Terminal',
      distanceKm: 65,
      estimatedDurationMinutes: 75,
    },
    {
      adda: mardanAdda._id,
      stand: standMrd1._id,
      originCity: 'Mardan',
      destinationCity: 'Islamabad',
      originTerminal: 'Mardan General Bus Adda',
      destinationTerminal: 'Faizabad Terminal Islamabad',
      distanceKm: 135,
      estimatedDurationMinutes: 120,
    },
    {
      adda: mardanAdda._id,
      stand: standMrd2._id,
      originCity: 'Mardan',
      destinationCity: 'Swat',
      originTerminal: 'Mardan Swat Stand',
      destinationTerminal: 'Mingora Swat Terminal',
      distanceKm: 115,
      estimatedDurationMinutes: 135,
    },
    {
      adda: mardanAdda._id,
      stand: standMrd1._id,
      originCity: 'Mardan',
      destinationCity: 'Lahore',
      originTerminal: 'Mardan General Bus Adda',
      destinationTerminal: 'Thokar Niaz Baig Lahore',
      distanceKm: 430,
      estimatedDurationMinutes: 330,
    },
    {
      adda: peshawarAdda._id,
      stand: standPsh1._id,
      originCity: 'Peshawar',
      destinationCity: 'Islamabad',
      originTerminal: 'Peshawar Ring Road Terminal',
      destinationTerminal: 'Faizabad Executive Terminal',
      distanceKm: 185,
      estimatedDurationMinutes: 150,
    },
    {
      adda: peshawarAdda._id,
      stand: standPsh1._id,
      originCity: 'Peshawar',
      destinationCity: 'Lahore',
      originTerminal: 'Peshawar Ring Road Terminal',
      destinationTerminal: 'Thokar Niaz Baig Motorway Terminal',
      distanceKm: 490,
      estimatedDurationMinutes: 360,
    },
  ];

  // Backfill any un-scoped existing routes safely BEFORE upserting routeSpecs
  const legacyRoutes = await BusRoute.find({ $or: [{ adda: null }, { adda: { $exists: false } }] });
  for (const lr of legacyRoutes) {
    const existingScoped = await BusRoute.findOne({
      adda: mardanAdda._id,
      originCity: lr.originCity,
      destinationCity: lr.destinationCity,
    });
    if (existingScoped && String(existingScoped._id) !== String(lr._id)) {
      await BusSchedule.updateMany({ route: lr._id }, { $set: { route: existingScoped._id } });
      await BusRoute.deleteOne({ _id: lr._id });
    } else {
      await BusRoute.updateOne({ _id: lr._id }, { $set: { adda: mardanAdda._id, stand: standMrd1._id } });
    }
  }

  const routes = [];
  for (const r of routeSpecs) {
    const doc = await BusRoute.findOneAndUpdate(
      { adda: r.adda, originCity: r.originCity, destinationCity: r.destinationCity },
      { $setOnInsert: r },
      { upsert: true, new: true }
    );
    routes.push(doc);
  }

  // Backfill any un-scoped existing buses, cars, bookings, expenses from v1
  await Promise.all([
    Bus.updateMany({ $or: [{ adda: null }, { adda: { $exists: false } }] }, { $set: { adda: mardanAdda._id, stand: standMrd1._id, approvalStatus: 'approved' } }),
    Car.updateMany({ $or: [{ adda: null }, { adda: { $exists: false } }] }, { $set: { adda: mardanAdda._id, stand: standMrd1._id } }),
    BusBooking.updateMany({ $or: [{ adda: null }, { adda: { $exists: false } }] }, { $set: { adda: mardanAdda._id, stand: standMrd1._id } }),
    CarBooking.updateMany({ $or: [{ adda: null }, { adda: { $exists: false } }] }, { $set: { adda: mardanAdda._id, stand: standMrd1._id } }),
    TripExpense.updateMany({ $or: [{ adda: null }, { adda: { $exists: false } }] }, { $set: { adda: mardanAdda._id, stand: standMrd1._id } }),
    BusSchedule.updateMany({ $or: [{ adda: null }, { adda: { $exists: false } }] }, { $set: { adda: mardanAdda._id, stand: standMrd1._id } }),
    DailyClosing.updateMany({ $or: [{ adda: null }, { adda: { $exists: false } }] }, { $set: { adda: mardanAdda._id, stand: standMrd1._id } }),
    TripSettlement.updateMany({ $or: [{ adda: null }, { adda: { $exists: false } }] }, { $set: { adda: mardanAdda._id, stand: standMrd1._id } }),
  ]);

  // 6. Schedules (only seed if empty, or ensure Peshawar schedule exists)
  const existingSchedules = await BusSchedule.countDocuments();
  if (existingSchedules === 0) {
    const scheduleTemplates = [
      { routeIdx: 0, busIdx: 1, driver: driverUser._id, stand: standMrd1._id, adda: mardanAdda._id, queue: 1, hour: 10, price: 950, featured: true },
      { routeIdx: 1, busIdx: 0, driver: driverUser._id, stand: standMrd1._id, adda: mardanAdda._id, queue: 2, hour: 14, price: 1450, featured: true },
      { routeIdx: 3, busIdx: 2, driver: driverUser._id, stand: standMrd1._id, adda: mardanAdda._id, queue: 3, hour: 21, price: 2750, featured: true },
      { routeIdx: 2, busIdx: 3, driver: driverUser2._id, stand: standMrd2._id, adda: mardanAdda._id, queue: 1, hour: 11, price: 1150, featured: true },
      { routeIdx: 4, busIdx: 4, driver: driver3User._id, stand: standPsh1._id, adda: peshawarAdda._id, queue: 1, hour: 12, price: 1650, featured: true },
      { routeIdx: 5, busIdx: 4, driver: driver3User._id, stand: standPsh1._id, adda: peshawarAdda._id, queue: 2, hour: 20, price: 2850, featured: false },
    ];

    for (const tpl of scheduleTemplates) {
      const route = routes[tpl.routeIdx];
      const bus = buses[tpl.busIdx];
      const dep = futureDate(0, tpl.hour, 0);
      if (dep.getTime() < Date.now() + 20 * 60 * 1000) {
        dep.setUTCDate(dep.getUTCDate() + 1);
      }
      const arr = new Date(dep.getTime() + route.estimatedDurationMinutes * 60 * 1000);
      const schedule = await BusSchedule.create({
        bus: bus._id,
        adda: tpl.adda,
        stand: tpl.stand,
        route: route._id,
        driver: tpl.driver,
        monshi: String(tpl.adda) === String(mardanAdda._id) ? monshiUser._id : monshi2User._id,
        queueNumber: tpl.queue,
        queueDateKey: toPktDateKey(dep),
        addaCommissionPkr: tpl.price >= 2000 ? 500 : 300,
        departureTime: dep,
        arrivalTime: arr,
        basePricePkr: tpl.price,
        isFeatured: tpl.featured,
        boardingPoints: [{ name: route.originTerminal, timeLabel: dep.toISOString().slice(11, 16) }],
        droppingPoints: [{ name: route.destinationTerminal, timeLabel: arr.toISOString().slice(11, 16) }],
      });
      await ensureSeatsForSchedule(schedule, bus);
    }
  } else {
    // Ensure Peshawar Adda also has a schedule
    const pshCount = await BusSchedule.countDocuments({ adda: peshawarAdda._id });
    if (pshCount === 0 && routes[4] && buses[4]) {
      const dep = futureDate(1, 12, 0);
      const arr = new Date(dep.getTime() + 150 * 60 * 1000);
      const sch = await BusSchedule.create({
        bus: buses[4]._id,
        adda: peshawarAdda._id,
        stand: standPsh1._id,
        route: routes[4]._id,
        driver: driver3User._id,
        monshi: monshi2User._id,
        queueNumber: 1,
        queueDateKey: toPktDateKey(dep),
        addaCommissionPkr: 400,
        departureTime: dep,
        arrivalTime: arr,
        basePricePkr: 1650,
        isFeatured: true,
      });
      await ensureSeatsForSchedule(sch, buses[4]);
    }
  }

  // 7. Cars
  const carSpecs = [
    {
      adda: mardanAdda._id,
      stand: standMrd1._id,
      name: 'Suzuki Alto VXL AGS',
      brand: 'Suzuki',
      model: 'Alto VXL',
      year: 2025,
      registrationNumber: 'ISB-CAR-101',
      category: 'Economy',
      transmission: 'Automatic',
      fuelType: 'Petrol',
      passengerCapacity: 4,
      luggageCapacity: 2,
      acAvailable: true,
      pricePerDayPkr: 5500,
      driverAvailable: true,
      selfDriveEligible: true,
      driverFeePerDayPkr: 2000,
      city: 'Mardan',
      primaryImage: 'asset:economy_car',
      images: ['asset:economy_car'],
      includedServices: ['Air Conditioning', 'Comprehensive Insurance', '24/7 Roadside Support'],
      specs: { engine: '660cc', mileage: '20 km/l', color: 'Pearl White', doors: 4 },
      rating: 4.6,
      reviewCount: 1,
      isFeatured: true,
    },
    {
      adda: mardanAdda._id,
      stand: standMrd1._id,
      name: 'Toyota Corolla Altis Grande',
      brand: 'Toyota',
      model: 'Corolla Altis 1.8',
      year: 2025,
      registrationNumber: 'PES-CAR-204',
      category: 'Sedan',
      transmission: 'Automatic',
      fuelType: 'Petrol',
      passengerCapacity: 5,
      luggageCapacity: 3,
      acAvailable: true,
      pricePerDayPkr: 9500,
      driverAvailable: true,
      selfDriveEligible: true,
      driverFeePerDayPkr: 2500,
      city: 'Peshawar',
      primaryImage: 'asset:sedan_car',
      images: ['asset:sedan_car'],
      includedServices: ['Dual-Zone Climate', 'Apple CarPlay', 'Chauffeur Option'],
      specs: { engine: '1800cc', mileage: '13 km/l', color: 'Metallic Silver', doors: 4 },
      rating: 4.8,
      reviewCount: 2,
      isFeatured: true,
    },
    {
      adda: peshawarAdda._id,
      stand: standPsh1._id,
      name: 'Toyota Fortuner Sigma 4',
      brand: 'Toyota',
      model: 'Fortuner 2.8D',
      year: 2025,
      registrationNumber: 'ISB-SUV-909',
      category: 'SUV',
      transmission: 'Automatic',
      fuelType: 'Diesel',
      passengerCapacity: 7,
      luggageCapacity: 5,
      acAvailable: true,
      pricePerDayPkr: 22000,
      driverAvailable: true,
      selfDriveEligible: false,
      driverFeePerDayPkr: 3500,
      city: 'Peshawar',
      primaryImage: 'asset:luxury_suv',
      images: ['asset:luxury_suv'],
      includedServices: ['4x4 Mountain Ready', 'Highway Chauffeur', 'Rear AC Vents'],
      specs: { engine: '2800cc Turbo Diesel', mileage: '10 km/l', color: 'Midnight Navy', doors: 5 },
      rating: 4.9,
      reviewCount: 2,
      isFeatured: true,
    },
  ];

  const cars = [];
  for (const car of carSpecs) {
    const doc = await Car.findOneAndUpdate(
      { registrationNumber: car.registrationNumber },
      { $setOnInsert: car },
      { upsert: true, new: true }
    );
    cars.push(doc);
  }

  // 8. Paid Seeded Bookings across both Addas so Analytics & Revenue never open at 0
  if ((await BusBooking.countDocuments()) === 0) {
    const mrdSchedules = await BusSchedule.find({ adda: mardanAdda._id }).populate('route');
    for (const sch of mrdSchedules.slice(0, 2)) {
      const seats = await BusSeat.find({ schedule: sch._id, status: 'available' }).limit(3);
      if (seats.length >= 2) {
        const chosen = seats.slice(0, 2);
        const subtotal = chosen.reduce((s, st) => s + st.pricePkr, 0);
        const total = subtotal + Math.round(subtotal * 0.05) + 150;
        const code = generateBookingCode('BUS');
        const b = await BusBooking.create({
          adda: sch.adda,
          stand: sch.stand,
          bookingCode: code,
          user: monshiUser._id,
          schedule: sch._id,
          seatIds: chosen.map((s) => s._id),
          seatNumbers: chosen.map((s) => s.seatNumber),
          passengers: chosen.map((s, idx) => ({
            name: idx === 0 ? 'طارق محمود' : 'زاہد خان',
            age: 30 + idx,
            gender: 'Male',
            seatNumber: s.seatNumber,
            contactPhone: '+923001119988',
          })),
          contactName: 'طارق محمود',
          contactPhone: '+923001119988',
          contactEmail: 'counter@mardanadda.pk',
          boardingPoint: sch.route?.originTerminal || 'Mardan Adda',
          droppingPoint: sch.route?.destinationTerminal || 'Destination',
          subtotalPkr: subtotal,
          taxPkr: Math.round(subtotal * 0.05),
          serviceChargePkr: 150,
          totalPkr: total,
          status: 'confirmed',
          paymentMethod: 'cash_counter',
          paymentStatus: 'paid',
          qrPayload: JSON.stringify({ bookingCode: code, brand: 'Mardan Adda' }),
        });
        await BusSeat.updateMany(
          { _id: { $in: chosen.map((s) => s._id) } },
          { $set: { status: 'booked', bookedByBooking: b._id } }
        );
      }
    }

    const pshSch = await BusSchedule.findOne({ adda: peshawarAdda._id }).populate('route');
    if (pshSch) {
      const seats = await BusSeat.find({ schedule: pshSch._id, status: 'available' }).limit(2);
      if (seats.length >= 2) {
        const subtotal = seats.reduce((s, st) => s + st.pricePkr, 0);
        const total = subtotal + Math.round(subtotal * 0.05) + 150;
        const code = generateBookingCode('BUS');
        const b = await BusBooking.create({
          adda: pshSch.adda,
          stand: pshSch.stand,
          bookingCode: code,
          user: monshi2User._id,
          schedule: pshSch._id,
          seatIds: seats.map((s) => s._id),
          seatNumbers: seats.map((s) => s.seatNumber),
          passengers: seats.map((s, idx) => ({
            name: idx === 0 ? 'Imran Khattak' : 'Bilal Yousafzai',
            age: 29,
            gender: 'Male',
            seatNumber: s.seatNumber,
            contactPhone: '+923007778899',
          })),
          contactName: 'Imran Khattak',
          contactPhone: '+923007778899',
          contactEmail: 'counter@peshawaradda.pk',
          boardingPoint: pshSch.route?.originTerminal || 'Peshawar Adda',
          droppingPoint: pshSch.route?.destinationTerminal || 'Destination',
          subtotalPkr: subtotal,
          taxPkr: Math.round(subtotal * 0.05),
          serviceChargePkr: 150,
          totalPkr: total,
          status: 'confirmed',
          paymentMethod: 'cash_counter',
          paymentStatus: 'paid',
          qrPayload: JSON.stringify({ bookingCode: code, brand: 'Mardan Adda' }),
        });
        await BusSeat.updateMany(
          { _id: { $in: seats.map((s) => s._id) } },
          { $set: { status: 'booked', bookedByBooking: b._id } }
        );
      }
    }
  }

  if ((await CarBooking.countDocuments()) === 0 && cars.length > 0) {
    const dep = new Date();
    const ret = new Date(dep.getTime() + 86400000);
    await CarBooking.create({
      adda: mardanAdda._id,
      stand: standMrd1._id,
      bookingCode: generateBookingCode('CAR'),
      user: monshiUser._id,
      car: cars[1]._id,
      tripType: 'round_trip',
      pickupLocation: 'Mardan General Adda',
      destination: 'Islamabad',
      pickupDate: dep,
      pickupTime: '09:00 AM',
      returnDate: ret,
      withDriver: true,
      customerDetails: { fullName: 'Faisal Khan', phone: '+923019998877', email: 'faisal@mardanadda.pk' },
      daysCount: 1,
      basePricePkr: 9500,
      driverFeePkr: 2500,
      taxPkr: 600,
      serviceChargePkr: 250,
      totalPkr: 12850,
      status: 'confirmed',
      paymentMethod: 'cash_counter',
      paymentStatus: 'paid',
    });
  }

  // 9. Trip Expenses
  if ((await TripExpense.countDocuments()) === 0) {
    const mrdSch = await BusSchedule.findOne({ adda: mardanAdda._id, driver: driverUser._id });
    const pshSch = await BusSchedule.findOne({ adda: peshawarAdda._id });
    await TripExpense.create([
      {
        adda: mardanAdda._id,
        stand: standMrd1._id,
        driver: driverUser._id,
        schedule: mrdSch?._id || null,
        vehicleLabel: 'PES-SLP-2026',
        category: 'fuel',
        amountPkr: 4500,
        expenseDate: new Date(),
        expenseTime: '10:30 AM',
        notes: 'ڈیزل مردان پمپ سے بھرایا گیا',
        status: 'approved',
        reviewedBy: managerUser._id,
        loggedBy: driverUser._id,
      },
      {
        adda: mardanAdda._id,
        stand: standMrd1._id,
        driver: driverUser._id,
        schedule: mrdSch?._id || null,
        vehicleLabel: 'PES-SLP-2026',
        category: 'toll',
        amountPkr: 650,
        expenseDate: new Date(),
        expenseTime: '12:15 PM',
        notes: 'موٹروے ایم ون ٹول ٹیکس',
        status: 'pending',
        loggedBy: driverUser._id,
      },
      {
        adda: peshawarAdda._id,
        stand: standPsh1._id,
        driver: driver3User._id,
        schedule: pshSch?._id || null,
        vehicleLabel: 'PSH-EXP-9090',
        category: 'maintenance',
        amountPkr: 1800,
        expenseDate: new Date(),
        expenseTime: '11:00 AM',
        notes: 'Oil & filter inspection',
        status: 'approved',
        reviewedBy: manager2User._id,
        loggedBy: driver3User._id,
      },
    ]);
  }

  // 10. Chats & Activity Logs
  if ((await ChatMessage.countDocuments()) === 0) {
    await ChatMessage.create([
      {
        adda: mardanAdda._id,
        stand: standMrd1._id,
        sender: monshiUser._id,
        recipient: driverUser._id,
        conversationKey: [String(monshiUser._id), String(driverUser._id)].sort().join('_'),
        text: 'السلام علیکم گل رحمان بھائی، آپ کا آج کا باری نمبر #1 ہے، گاڑی تیار رکھیں۔',
      },
      {
        adda: mardanAdda._id,
        stand: standMrd1._id,
        sender: driverUser._id,
        recipient: monshiUser._id,
        conversationKey: [String(monshiUser._id), String(driverUser._id)].sort().join('_'),
        text: 'وعلیکم السلام منشی صاحب، جی گاڑی مردان اڈہ بے پر موجود ہے، مسافر آ رہے ہیں۔',
      },
      {
        adda: mardanAdda._id,
        stand: standMrd1._id,
        sender: managerUser._id,
        recipient: monshiUser._id,
        conversationKey: [String(managerUser._id), String(monshiUser._id)].sort().join('_'),
        text: 'بلال بھائی، شام کے روزنامچہ اور باری نمبر لسٹ کی رپورٹ اپڈیٹ رکھیں۔',
      },
      {
        adda: mardanAdda._id,
        sender: superAdminUser._id,
        recipient: managerUser._id,
        conversationKey: [String(superAdminUser._id), String(managerUser._id)].sort().join('_'),
        text: 'Welcome Haji Farmanullah! Mardan General Adda live monitoring is active.',
      },
    ]);
  }

  if ((await ActivityLog.countDocuments()) === 0) {
    await ActivityLog.create([
      {
        actor: superAdminUser._id,
        actorName: superAdminUser.fullName,
        actorRole: 'super_admin',
        action: 'ADDA_CREATED',
        adda: mardanAdda._id,
        stand: standMrd1._id,
        summary: 'Mardan General Adda (MRD-001) initialized with 2 operational stands.',
      },
      {
        actor: monshiUser._id,
        actorName: monshiUser.fullName,
        actorRole: 'monshi',
        action: 'QUEUE_ASSIGNED',
        adda: mardanAdda._id,
        stand: standMrd1._id,
        summary: 'Assigned Bari #1 (PES-SLP-2026) and #2 (ISB-LUX-4012) at Gate 1.',
      },
    ]);
  }

  // Reviews
  if ((await Review.countDocuments()) === 0 && buses.length > 0 && cars.length > 0) {
    await Review.create([
      {
        user: demoCustomer._id,
        targetType: 'Bus',
        targetId: buses[0]._id,
        rating: 5,
        title: 'Best overnight sleeper on M-1/M-2',
        comment: 'Smooth ride and arrived right on time.',
      },
    ]);
  }

  return {
    addasCount: await Adda.countDocuments(),
    standsCount: await Stand.countDocuments(),
    superAdminUser,
    managerUser,
    monshiUser,
    driverUser,
    demoCustomer,
    busesCount: buses.length,
    routesCount: routes.length,
    carsCount: cars.length,
  };
}

if (require.main === module) {
  connectDB(env.mongoUri)
    .then(async () => {
      const clear = process.argv.includes('--fresh');
      const summary = await seedDatabase({ clearExisting: clear });
      console.log('[Seed] Multi-Adda database seeded successfully:', {
        addasCount: summary.addasCount,
        standsCount: summary.standsCount,
        busesCount: summary.busesCount,
      });
      await mongoose.disconnect();
      process.exit(0);
    })
    .catch((err) => {
      console.error('[Seed Error]', err);
      process.exit(1);
    });
}

module.exports = { seedDatabase };
