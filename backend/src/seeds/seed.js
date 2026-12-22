const mongoose = require('mongoose');
const env = require('../config/env');
const { connectDB } = require('../config/db');
const User = require('../models/User');
const BusCompany = require('../models/BusCompany');
const Bus = require('../models/Bus');
const BusRoute = require('../models/BusRoute');
const BusSchedule = require('../models/BusSchedule');
const BusSeat = require('../models/BusSeat');
const Car = require('../models/Car');
const Review = require('../models/Review');
const Notification = require('../models/Notification');
const BusBooking = require('../models/BusBooking');
const TripExpense = require('../models/TripExpense');
const { ensureSeatsForSchedule } = require('../services/seatGeneratorService');
const { generateBookingCode } = require('../utils/bookingUtils');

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
      TripExpense.deleteMany({}),
    ]);
  }

  // 1. Demo Users (Mardan Adda Management + Legacy Test Accounts)
  const customerPass = await User.hashPassword('Demo@12345');
  const adminPass = await User.hashPassword('Admin@12345');
  const managerPass = await User.hashPassword('Manager@12345');
  const monshiPass = await User.hashPassword('Monshi@12345');
  const driverPass = await User.hashPassword('Driver@12345');

  const managerUser = await User.findOneAndUpdate(
    { email: 'manager@mardanadda.pk' },
    {
      $setOnInsert: {
        fullName: 'حاجی فارمان اللہ (منیجر)',
        email: 'manager@mardanadda.pk',
        phone: '+923009876543',
        passwordHash: managerPass,
        role: 'manager',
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
        city: 'Mardan',
        licenseNumber: 'KPK-MRD-88109',
        assignedVehicle: 'SWT-STD-5510',
      },
    },
    { upsert: true, new: true }
  );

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
          {
            type: 'cash_counter',
            label: 'Cash on Counter / Pickup',
            maskedIdentifier: 'Pay in PKR',
            isDefault: true,
          },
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
        city: 'Mardan',
      },
    },
    { upsert: true, new: true }
  );

  // 2. Bus Companies (Demo)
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

  // 3. Buses
  const busSpecs = [
    {
      company: companies.KHS._id,
      name: 'Karakoram Night Sleeper 700',
      registrationNumber: 'PES-SLP-2026',
      busType: 'Sleeper',
      layoutType: 'sleeper_2x1',
      totalSeats: 24,
      amenities: ['Wi-Fi', 'AC', 'Charging', 'Blanket', 'Food', 'Entertainment'],
      primaryImage: 'asset:sleeper_bus',
      images: ['asset:sleeper_bus', 'asset:luxury_coach'],
      description: 'Full-flat upper & lower sleeper berths with privacy curtains, USB-C power, warm blankets, and hot dinner box.',
      rating: 4.9,
      reviewCount: 2,
    },
    {
      company: companies.RKC._id,
      name: 'Royal Business Class Cruiser',
      registrationNumber: 'ISB-LUX-4012',
      busType: 'Luxury',
      layoutType: 'luxury_2x1',
      totalSeats: 30,
      amenities: ['Wi-Fi', 'AC', 'Charging', 'Food', 'Entertainment'],
      primaryImage: 'asset:luxury_coach',
      images: ['asset:luxury_coach', 'asset:sleeper_bus'],
      description: '2x1 wide leather recliners with calf support, high-speed 4G Wi-Fi, seatback screens, and onboard refreshments.',
      rating: 4.8,
      reviewCount: 1,
    },
    {
      company: companies.IEE._id,
      name: 'Indus Executive Motorway Liner',
      registrationNumber: 'LHR-EXC-8820',
      busType: 'Executive',
      layoutType: 'luxury_2x1',
      totalSeats: 33,
      amenities: ['Wi-Fi', 'AC', 'Charging', 'Food'],
      primaryImage: 'asset:luxury_coach',
      images: ['asset:luxury_coach', 'asset:standard_bus'],
      description: 'Business-oriented M-1/M-2 express coach with ergonomic legroom and dedicated luggage bays.',
      rating: 4.7,
      reviewCount: 1,
    },
    {
      company: companies.SAT._id,
      name: 'Swat Valley Express Standard',
      registrationNumber: 'SWT-STD-5510',
      busType: 'Standard',
      layoutType: 'standard_2x2',
      totalSeats: 40,
      amenities: ['AC', 'Charging', 'Wi-Fi'],
      primaryImage: 'asset:standard_bus',
      images: ['asset:standard_bus'],
      description: 'Reliable climate-controlled intercity coach ideal for daytime travel across KP and Punjab.',
      rating: 4.5,
      reviewCount: 1,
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

  // 4. Pakistan & Mardan Adda Routes
  const routeSpecs = [
    {
      originCity: 'Mardan',
      destinationCity: 'Peshawar',
      originTerminal: 'Mardan General Bus Adda',
      destinationTerminal: 'Peshawar Ring Road Terminal',
      distanceKm: 65,
      estimatedDurationMinutes: 75,
      originCoords: { lat: 34.1986, lng: 72.0404 },
      destinationCoords: { lat: 34.0151, lng: 71.5249 },
    },
    {
      originCity: 'Mardan',
      destinationCity: 'Islamabad',
      originTerminal: 'Mardan General Bus Adda',
      destinationTerminal: 'Faizabad Terminal Islamabad',
      distanceKm: 135,
      estimatedDurationMinutes: 120,
      originCoords: { lat: 34.1986, lng: 72.0404 },
      destinationCoords: { lat: 33.6844, lng: 73.0479 },
    },
    {
      originCity: 'Mardan',
      destinationCity: 'Swat',
      originTerminal: 'Mardan General Bus Adda',
      destinationTerminal: 'Mingora Swat Terminal',
      distanceKm: 115,
      estimatedDurationMinutes: 135,
      originCoords: { lat: 34.1986, lng: 72.0404 },
      destinationCoords: { lat: 34.7717, lng: 72.3602 },
    },
    {
      originCity: 'Mardan',
      destinationCity: 'Lahore',
      originTerminal: 'Mardan General Bus Adda',
      destinationTerminal: 'Thokar Niaz Baig Lahore',
      distanceKm: 430,
      estimatedDurationMinutes: 330,
      originCoords: { lat: 34.1986, lng: 72.0404 },
      destinationCoords: { lat: 31.5204, lng: 74.3587 },
    },
    {
      originCity: 'Peshawar',
      destinationCity: 'Islamabad',
      originTerminal: 'Peshawar Ring Road Terminal',
      destinationTerminal: 'Faizabad / M-1 Interchange Terminal',
      distanceKm: 185,
      estimatedDurationMinutes: 150,
      originCoords: { lat: 34.0151, lng: 71.5249 },
      destinationCoords: { lat: 33.6844, lng: 73.0479 },
    },
    {
      originCity: 'Islamabad',
      destinationCity: 'Lahore',
      originTerminal: 'Faizabad Executive Terminal',
      destinationTerminal: 'Thokar Niaz Baig Motorway Terminal',
      distanceKm: 375,
      estimatedDurationMinutes: 270,
      originCoords: { lat: 33.6844, lng: 73.0479 },
      destinationCoords: { lat: 31.5204, lng: 74.3587 },
    },
    {
      originCity: 'Peshawar',
      destinationCity: 'Lahore',
      originTerminal: 'Peshawar Ring Road Terminal',
      destinationTerminal: 'Thokar Niaz Baig Motorway Terminal',
      distanceKm: 490,
      estimatedDurationMinutes: 360,
      originCoords: { lat: 34.0151, lng: 71.5249 },
      destinationCoords: { lat: 31.5204, lng: 74.3587 },
    },
    {
      originCity: 'Peshawar',
      destinationCity: 'Swat',
      originTerminal: 'Peshawar General Bus Stand',
      destinationTerminal: 'Mingora Swat Express Terminal',
      distanceKm: 175,
      estimatedDurationMinutes: 180,
      originCoords: { lat: 34.0151, lng: 71.5249 },
      destinationCoords: { lat: 34.7717, lng: 72.3602 },
    },
    {
      originCity: 'Lahore',
      destinationCity: 'Islamabad',
      originTerminal: 'Thokar Niaz Baig Motorway Terminal',
      destinationTerminal: 'Faizabad Executive Terminal',
      distanceKm: 375,
      estimatedDurationMinutes: 270,
      originCoords: { lat: 31.5204, lng: 74.3587 },
      destinationCoords: { lat: 33.6844, lng: 73.0479 },
    },
    {
      originCity: 'Islamabad',
      destinationCity: 'Peshawar',
      originTerminal: 'Faizabad Executive Terminal',
      destinationTerminal: 'Peshawar Ring Road Terminal',
      distanceKm: 185,
      estimatedDurationMinutes: 150,
      originCoords: { lat: 33.6844, lng: 73.0479 },
      destinationCoords: { lat: 34.0151, lng: 71.5249 },
    },
  ];

  const routes = [];
  for (const r of routeSpecs) {
    const doc = await BusRoute.findOneAndUpdate(
      { originCity: r.originCity, destinationCity: r.destinationCity },
      { $setOnInsert: r },
      { upsert: true, new: true }
    );
    routes.push(doc);
  }

  // 5. Schedules for today + next 3 days
  const existingSchedules = await BusSchedule.countDocuments();
  if (existingSchedules === 0) {
    const scheduleTemplates = [
      { routeIdx: 0, busIdx: 3, hour: 9, price: 1450, featured: false },
      { routeIdx: 0, busIdx: 1, hour: 14, price: 1950, featured: true },
      { routeIdx: 1, busIdx: 2, hour: 10, price: 2650, featured: true },
      { routeIdx: 1, busIdx: 0, hour: 22, price: 3400, featured: true },
      { routeIdx: 2, busIdx: 0, hour: 21, price: 4200, featured: true },
      { routeIdx: 2, busIdx: 1, hour: 8, price: 3300, featured: false },
      { routeIdx: 3, busIdx: 3, hour: 8, price: 1600, featured: true },
      { routeIdx: 3, busIdx: 2, hour: 15, price: 2100, featured: false },
      { routeIdx: 4, busIdx: 1, hour: 11, price: 2750, featured: true },
      { routeIdx: 5, busIdx: 2, hour: 16, price: 1850, featured: false },
    ];

    let queueCounter = 1;
    for (let day = 0; day <= 3; day += 1) {
      for (const tpl of scheduleTemplates) {
        const route = routes[tpl.routeIdx];
        const bus = buses[tpl.busIdx];
        const dep = futureDate(day, tpl.hour, 0);
        if (dep.getTime() < Date.now() + 30 * 60 * 1000) {
          dep.setUTCDate(dep.getUTCDate() + 4);
        }
        const arr = new Date(dep.getTime() + route.estimatedDurationMinutes * 60 * 1000);
        const assignedDriver = queueCounter % 2 === 1 ? driverUser._id : driverUser2._id;
        const schedule = await BusSchedule.create({
          bus: bus._id,
          route: route._id,
          driver: assignedDriver,
          monshi: monshiUser._id,
          queueNumber: queueCounter,
          addaCommissionPkr: tpl.price >= 2500 ? 500 : 300,
          departureTime: dep,
          arrivalTime: arr,
          basePricePkr: tpl.price,
          isFeatured: tpl.featured && day === 1,
          boardingPoints: [
            { name: route.originTerminal, timeLabel: dep.toISOString().slice(11, 16) },
          ],
          droppingPoints: [
            { name: route.destinationTerminal, timeLabel: arr.toISOString().slice(11, 16) },
          ],
        });
        queueCounter += 1;
        await ensureSeatsForSchedule(schedule, bus);
      }
    }
  }

  // 6. Cars across all 5 categories
  const carSpecs = [
    {
      name: 'Suzuki Alto VXL AGS (Demo)',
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
      city: 'Islamabad',
      primaryImage: 'asset:economy_car',
      images: ['asset:economy_car'],
      includedServices: ['Air Conditioning', 'Comprehensive Insurance', '24/7 Roadside Support'],
      specs: { engine: '660cc', mileage: '20 km/l', color: 'Pearl White', doors: 4 },
      rating: 4.6,
      reviewCount: 1,
      isFeatured: true,
    },
    {
      name: 'Toyota Corolla Altis Grande (Demo)',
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
      includedServices: ['Dual-Zone Climate', 'Apple CarPlay / Android Auto', 'Chauffeur Option'],
      specs: { engine: '1800cc', mileage: '13 km/l', color: 'Metallic Silver', doors: 4 },
      rating: 4.8,
      reviewCount: 2,
      isFeatured: true,
    },
    {
      name: 'Toyota Fortuner Sigma 4 (Demo)',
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
      city: 'Islamabad',
      primaryImage: 'asset:luxury_suv',
      images: ['asset:luxury_suv'],
      includedServices: ['4x4 Mountain Ready', 'Experienced Highway Chauffeur', 'Rear AC Vents'],
      specs: { engine: '2800cc Turbo Diesel', mileage: '10 km/l', color: 'Midnight Navy', doors: 5 },
      rating: 4.9,
      reviewCount: 2,
      isFeatured: true,
    },
    {
      name: 'Honda Civic RS Turbo (Demo)',
      brand: 'Honda',
      model: 'Civic RS',
      year: 2025,
      registrationNumber: 'LHR-LUX-777',
      category: 'Luxury',
      transmission: 'Automatic',
      fuelType: 'Petrol',
      passengerCapacity: 5,
      luggageCapacity: 3,
      acAvailable: true,
      pricePerDayPkr: 15500,
      driverAvailable: true,
      selfDriveEligible: true,
      driverFeePerDayPkr: 3000,
      city: 'Lahore',
      primaryImage: 'asset:sedan_car',
      images: ['asset:sedan_car', 'asset:luxury_suv'],
      includedServices: ['Leather Interior', 'Executive Chauffeur Option', 'Motorway M-Tag Ready'],
      specs: { engine: '1500cc Turbo', mileage: '14 km/l', color: 'Obsidian Grey', doors: 4 },
      rating: 4.8,
      reviewCount: 1,
      isFeatured: true,
    },
    {
      name: 'Toyota Hiace Grand Cabin (Demo)',
      brand: 'Toyota',
      model: 'Grand Cabin',
      year: 2024,
      registrationNumber: 'SWT-FAM-331',
      category: 'Family',
      transmission: 'Manual',
      fuelType: 'Diesel',
      passengerCapacity: 11,
      luggageCapacity: 8,
      acAvailable: true,
      pricePerDayPkr: 14500,
      driverAvailable: true,
      selfDriveEligible: false,
      driverFeePerDayPkr: 3000,
      city: 'Swat',
      primaryImage: 'asset:luxury_suv',
      images: ['asset:luxury_suv'],
      includedServices: ['11 Reclining Seats', 'Mountain Tour Driver', 'Roof Luggage Rack'],
      specs: { engine: '2700cc', mileage: '9 km/l', color: 'Pearl White', doors: 4 },
      rating: 4.7,
      reviewCount: 1,
      isFeatured: false,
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

  // 7. Sample reviews & welcome notification
  if ((await Review.countDocuments()) === 0) {
    await Review.create([
      {
        user: demoCustomer._id,
        targetType: 'Bus',
        targetId: buses[0]._id,
        rating: 5,
        title: 'Best overnight sleeper on M-1/M-2',
        comment: 'Smooth ride from Peshawar to Lahore. Clean blankets, quiet cabin, and arrived right on time.',
      },
      {
        user: demoCustomer._id,
        targetType: 'Car',
        targetId: cars[2]._id,
        rating: 5,
        title: 'Ideal for northern family trips',
        comment: 'Spacious Fortuner with a polite and experienced driver for our Islamabad to Swat trip.',
      },
    ]);
  }

  if ((await Notification.countDocuments({ user: demoCustomer._id })) === 0) {
    await Notification.create({
      user: demoCustomer._id,
      title: 'Mardan Adda Operations Active',
      message: 'Welcome to Mardan Adda Management System.',
      category: 'system',
    });
  }

  // 8. Sample Counter Bookings & Trip Expenses for Management Dashboards
  if ((await BusBooking.countDocuments()) === 0) {
    const firstSchedule = await BusSchedule.findOne({ driver: driverUser._id }).populate('route');
    if (firstSchedule) {
      const seats = await BusSeat.find({ schedule: firstSchedule._id, status: 'available' }).limit(2);
      if (seats.length >= 2) {
        const code1 = generateBookingCode('BUS');
        const b1 = await BusBooking.create({
          bookingCode: code1,
          user: monshiUser._id,
          schedule: firstSchedule._id,
          seatIds: [seats[0]._id, seats[1]._id],
          seatNumbers: [seats[0].seatNumber, seats[1].seatNumber],
          passengers: [
            { name: 'طارق محمود', age: 34, gender: 'Male', seatNumber: seats[0].seatNumber, contactPhone: '+923001119988' },
            { name: 'زاہد خان', age: 29, gender: 'Male', seatNumber: seats[1].seatNumber, contactPhone: '+923002229988' },
          ],
          contactName: 'طارق محمود',
          contactPhone: '+923001119988',
          contactEmail: 'counter@mardanadda.pk',
          boardingPoint: firstSchedule.route?.originTerminal || 'Mardan Adda',
          droppingPoint: firstSchedule.route?.destinationTerminal || 'Destination',
          subtotalPkr: seats[0].pricePkr + seats[1].pricePkr,
          taxPkr: 0,
          serviceChargePkr: 150,
          totalPkr: seats[0].pricePkr + seats[1].pricePkr + 150,
          status: 'confirmed',
          paymentMethod: 'cash_counter',
          paymentStatus: 'paid',
          qrPayload: JSON.stringify({ bookingCode: code1, brand: 'Mardan Adda' }),
        });
        await BusSeat.updateMany(
          { _id: { $in: [seats[0]._id, seats[1]._id] } },
          { $set: { status: 'booked', booking: b1._id } }
        );
      }
    }
  }

  if ((await TripExpense.countDocuments()) === 0) {
    const firstSchedule = await BusSchedule.findOne({ driver: driverUser._id });
    await TripExpense.create([
      {
        driver: driverUser._id,
        schedule: firstSchedule?._id || null,
        vehicleLabel: 'PES-SLP-2026',
        category: 'fuel',
        amountPkr: 8500,
        notes: 'ڈیزل مردان پمپ سے بھرایا گیا',
        status: 'approved',
        loggedBy: driverUser._id,
      },
      {
        driver: driverUser._id,
        schedule: firstSchedule?._id || null,
        vehicleLabel: 'PES-SLP-2026',
        category: 'toll',
        amountPkr: 650,
        notes: 'موٹروے ایم ون ٹول ٹیکس',
        status: 'pending',
        loggedBy: driverUser._id,
      },
    ]);
  }

  return {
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
      console.log('[Seed] Database seeded successfully:', summary);
      await mongoose.disconnect();
      process.exit(0);
    })
    .catch((err) => {
      console.error('[Seed Error]', err);
      process.exit(1);
    });
}

module.exports = { seedDatabase };
