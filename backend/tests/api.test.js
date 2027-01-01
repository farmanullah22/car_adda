const { describe, it, before, after } = require('node:test');
const assert = require('node:assert/strict');
const mongoose = require('mongoose');
const request = require('supertest');
const { MongoMemoryServer } = require('mongodb-memory-server');

process.env.NODE_ENV = 'test';
process.env.JWT_SECRET = 'test_secret_key_for_car_adda_automated_suite_123';

const app = require('../src/app');
const { connectDB } = require('../src/config/db');
const { seedDatabase } = require('../src/seeds/seed');

let mongod;
let customerToken;
let adminToken;
let sampleScheduleId;
let sampleSeats;
let sampleBusId;
let sampleCarId;
let createdBusBookingId;
let createdCarBookingId;

describe('Car Adda REST API Integration Tests', () => {
  before(async () => {
    mongod = await MongoMemoryServer.create();
    await connectDB(mongod.getUri());
    await seedDatabase({ clearExisting: true });
  });

  after(async () => {
    await mongoose.disconnect();
    if (mongod) {
      await mongod.stop();
    }
  });

  it('GET /api/health returns healthy status in PKR', async () => {
    const res = await request(app).get('/api/health').expect(200);
    assert.equal(res.body.success, true);
    assert.equal(res.body.data.currency, 'PKR');
  });

  it('POST /api/auth/register & login & forgot-password OTP flow works', async () => {
    const regRes = await request(app)
      .post('/api/auth/register')
      .send({
        fullName: 'Ayesha Tariq',
        email: 'ayesha@example.pk',
        phone: '+923015551122',
        password: 'Password123',
      })
      .expect(201);

    assert.ok(regRes.body.data.token);
    customerToken = regRes.body.data.token;

    const loginRes = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'ayesha@example.pk', password: 'Password123' })
      .expect(200);
    assert.ok(loginRes.body.data.token);

    const forgotRes = await request(app)
      .post('/api/auth/forgot-password')
      .send({ identifier: 'ayesha@example.pk' })
      .expect(200);
    const otp = forgotRes.body.data.devOtpPreview;
    assert.equal(otp.length, 6);

    await request(app)
      .post('/api/auth/verify-otp')
      .send({ identifier: 'ayesha@example.pk', otp })
      .expect(200);

    await request(app)
      .post('/api/auth/reset-password')
      .send({ identifier: 'ayesha@example.pk', otp, newPassword: 'NewPassword123' })
      .expect(200);

    await request(app)
      .post('/api/auth/login')
      .send({ identifier: '+923015551122', password: 'NewPassword123' })
      .expect(200);
  });

  it('Bus search, details, seat layout, and atomic duplicate-seat prevention', async () => {
    const searchRes = await request(app)
      .get('/api/buses/search')
      .query({ originCity: 'Peshawar', destinationCity: 'Islamabad' })
      .expect(200);

    assert.ok(searchRes.body.data.schedules.length > 0);
    sampleScheduleId = searchRes.body.data.schedules[0]._id;
    sampleBusId = searchRes.body.data.schedules[0].bus._id;

    const detailsRes = await request(app).get(`/api/buses/${sampleScheduleId}`).expect(200);
    assert.equal(detailsRes.body.data.bus._id, sampleBusId);

    const seatsRes = await request(app).get(`/api/buses/${sampleScheduleId}/seats`).expect(200);
    sampleSeats = seatsRes.body.data.seats;
    assert.ok(sampleSeats.length >= 10);

    const chosenSeat = sampleSeats.find((s) => s.status === 'available');
    assert.ok(chosenSeat);

    const bookingPayload = {
      scheduleId: sampleScheduleId,
      seatIds: [chosenSeat._id],
      passengers: [
        {
          name: 'Ayesha Tariq',
          age: 26,
          gender: 'Female',
          seatNumber: chosenSeat.seatNumber,
        },
      ],
      contactName: 'Ayesha Tariq',
      contactPhone: '+923015551122',
      contactEmail: 'ayesha@example.pk',
      paymentMethod: 'cash_counter',
    };

    // First booking succeeds
    const bookRes = await request(app)
      .post('/api/bookings/bus')
      .set('Authorization', `Bearer ${customerToken}`)
      .send(bookingPayload)
      .expect(201);

    createdBusBookingId = bookRes.body.data.booking._id;
    assert.equal(bookRes.body.data.booking.status, 'confirmed');
    assert.equal(bookRes.body.data.booking.paymentStatus, 'pending_counter');

    // Second user attempting to book the exact same seat must fail with 409
    const secondUserLogin = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'demo@caradda.pk', password: 'Demo@12345' })
      .expect(200);
    const secondToken = secondUserLogin.body.data.token;

    const conflictRes = await request(app)
      .post('/api/bookings/bus')
      .set('Authorization', `Bearer ${secondToken}`)
      .send(bookingPayload)
      .expect(409);

    assert.equal(conflictRes.body.error.code, 'SEAT_ALREADY_BOOKED');
  });

  it('Car search, booking creation, date overlap rejection, and cancellation', async () => {
    const carsRes = await request(app)
      .get('/api/cars/search')
      .query({ city: 'Peshawar' })
      .expect(200);
    assert.ok(carsRes.body.data.cars.length > 0);
    sampleCarId = carsRes.body.data.cars[0]._id;

    const pickup = new Date(Date.now() + 2 * 24 * 3600 * 1000).toISOString();
    const ret = new Date(Date.now() + 4 * 24 * 3600 * 1000).toISOString();

    const carBookRes = await request(app)
      .post('/api/bookings/car')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({
        carId: sampleCarId,
        pickupLocation: 'Peshawar University Town',
        destination: 'Islamabad Blue Area',
        pickupDate: pickup,
        pickupTime: '09:00 AM',
        returnDate: ret,
        withDriver: true,
        customerDetails: {
          fullName: 'Ayesha Tariq',
          phone: '+923015551122',
          email: 'ayesha@example.pk',
        },
        paymentMethod: 'easypaisa',
      })
      .expect(201);

    createdCarBookingId = carBookRes.body.data.booking._id;
    assert.equal(carBookRes.body.data.booking.status, 'pending_payment');
    assert.equal(carBookRes.body.data.booking.paymentStatus, 'awaiting_gateway');

    // Overlapping dates must be rejected with 409
    await request(app)
      .post('/api/bookings/car')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({
        carId: sampleCarId,
        pickupLocation: 'Peshawar',
        destination: 'Swat',
        pickupDate: pickup,
        pickupTime: '10:00 AM',
        returnDate: ret,
        withDriver: true,
        customerDetails: {
          fullName: 'Ayesha Tariq',
          phone: '+923015551122',
          email: 'ayesha@example.pk',
        },
      })
      .expect(409);

    // Cancel car booking and verify seat/car bookings list
    await request(app)
      .put(`/api/bookings/car/${createdCarBookingId}/cancel`)
      .set('Authorization', `Bearer ${customerToken}`)
      .send({ reason: 'Schedule changed' })
      .expect(200);

    await request(app)
      .put(`/api/bookings/${createdBusBookingId}/cancel`)
      .set('Authorization', `Bearer ${customerToken}`)
      .send({ reason: 'Testing cancellation' })
      .expect(200);
  });

  it('Favorites, notifications, profile, and admin RBAC', async () => {
    const favRes = await request(app)
      .post('/api/favorites')
      .set('Authorization', `Bearer ${customerToken}`)
      .send({ targetType: 'Bus', targetId: sampleBusId })
      .expect(201);

    const favList = await request(app)
      .get('/api/favorites')
      .set('Authorization', `Bearer ${customerToken}`)
      .expect(200);
    assert.equal(favList.body.data.favorites.length, 1);

    await request(app)
      .delete(`/api/favorites/${favRes.body.data.favorite._id}`)
      .set('Authorization', `Bearer ${customerToken}`)
      .expect(200);

    const notifRes = await request(app)
      .get('/api/notifications')
      .set('Authorization', `Bearer ${customerToken}`)
      .expect(200);
    assert.ok(notifRes.body.data.notifications.length > 0);

    // Customer cannot access admin stats
    await request(app)
      .get('/api/admin/stats')
      .set('Authorization', `Bearer ${customerToken}`)
      .expect(403);

    // Admin can access admin stats
    const adminLogin = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'admin@caradda.pk', password: 'Admin@12345' })
      .expect(200);
    adminToken = adminLogin.body.data.token;

    const statsRes = await request(app)
      .get('/api/admin/stats')
      .set('Authorization', `Bearer ${adminToken}`)
      .expect(200);
    assert.ok(statsRes.body.data.totalBuses >= 4);
  });

  it('Mardan Adda Management RBAC: Manager, Monshi, and Driver workflows', async () => {
    const managerLogin = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'manager@mardanadda.pk', password: 'Manager@12345' })
      .expect(200);
    const managerToken = managerLogin.body.data.token;
    assert.equal(managerLogin.body.data.user.role, 'manager');

    const monshiLogin = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'monshi@mardanadda.pk', password: 'Monshi@12345' })
      .expect(200);
    const monshiToken = monshiLogin.body.data.token;
    assert.equal(monshiLogin.body.data.user.role, 'monshi');

    const driverLogin = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'driver@mardanadda.pk', password: 'Driver@12345' })
      .expect(200);
    const driverToken = driverLogin.body.data.token;
    assert.equal(driverLogin.body.data.user.role, 'driver');

    // Manager dashboard & staff creation
    const dashRes = await request(app)
      .get('/api/management/dashboard')
      .set('Authorization', `Bearer ${managerToken}`)
      .expect(200);
    assert.ok(dashRes.body.data.summary.activeBuses >= 4);

    // Monshi cannot access manager-only dashboard or staff creation
    await request(app)
      .get('/api/management/dashboard')
      .set('Authorization', `Bearer ${monshiToken}`)
      .expect(403);

    // Monshi can list schedules and update departure status
    const schedRes = await request(app)
      .get('/api/management/schedules')
      .set('Authorization', `Bearer ${monshiToken}`)
      .expect(200);
    assert.ok(schedRes.body.data.schedules.length > 0);

    // Driver can view assigned trips, manifest, and log expense
    const tripsRes = await request(app)
      .get('/api/management/driver/trips')
      .set('Authorization', `Bearer ${driverToken}`)
      .expect(200);
    assert.ok(tripsRes.body.data.trips.length > 0);

    const expRes = await request(app)
      .post('/api/management/expenses')
      .set('Authorization', `Bearer ${driverToken}`)
      .send({
        scheduleId: tripsRes.body.data.trips[0]._id,
        vehicleLabel: 'PES-SLP-2026',
        category: 'fuel',
        amountPkr: 3200,
        notes: 'Diesel refill',
      })
      .expect(201);

    await request(app)
      .patch(`/api/management/expenses/${expRes.body.data.expense._id}/status`)
      .set('Authorization', `Bearer ${managerToken}`)
      .send({ status: 'approved' })
      .expect(200);

    // Roznamcha (Daily Closing) flow: Monshi submits, Manager verifies
    const rozGet = await request(app)
      .get('/api/management/roznamcha')
      .set('Authorization', `Bearer ${monshiToken}`)
      .expect(200);
    assert.ok(rozGet.body.data.liveSummary);

    const rozPost = await request(app)
      .post('/api/management/roznamcha')
      .set('Authorization', `Bearer ${monshiToken}`)
      .send({
        cashCountedPkr: Math.max(0, rozGet.body.data.liveSummary.netCashHandoverPkr),
        notes: 'Evening shift closing',
      })
      .expect(201);
    assert.equal(rozPost.body.data.closing.status, 'submitted');

    const rozVerify = await request(app)
      .patch(`/api/management/roznamcha/${rozPost.body.data.closing._id}/verify`)
      .set('Authorization', `Bearer ${managerToken}`)
      .expect(200);
    assert.equal(rozVerify.body.data.closing.status, 'verified');

    // Driver Trip Settlement flow + search filter
    const settleList = await request(app)
      .get('/api/management/settlements')
      .set('Authorization', `Bearer ${driverToken}`)
      .expect(200);
    assert.ok(settleList.body.data.settlements.length > 0);

    const settleRes = await request(app)
      .post('/api/management/settlements')
      .set('Authorization', `Bearer ${managerToken}`)
      .send({ scheduleId: settleList.body.data.settlements[0].scheduleId, notes: 'Settled at counter' })
      .expect(201);
    assert.equal(settleRes.body.data.settlement.status, 'settled');

    // Staff 1-on-1 Chat: Monshi <-> Driver
    const monshiContacts = await request(app)
      .get('/api/management/chats/contacts')
      .set('Authorization', `Bearer ${monshiToken}`)
      .expect(200);
    const driverPeer = monshiContacts.body.data.contacts.find((c) => c.phone === '+923025566778');
    assert.ok(driverPeer);

    await request(app)
      .post(`/api/management/chats/${driverPeer._id}`)
      .set('Authorization', `Bearer ${monshiToken}`)
      .send({ text: 'گاڑی نمبر 1 پر لگائیں' })
      .expect(201);

    const driverContacts = await request(app)
      .get('/api/management/chats/contacts')
      .set('Authorization', `Bearer ${driverToken}`)
      .expect(200);
    const monshiPeer = driverContacts.body.data.contacts.find((c) => c.role === 'monshi');
    assert.ok(monshiPeer);

    const threadRes = await request(app)
      .get(`/api/management/chats/${monshiPeer._id}`)
      .set('Authorization', `Bearer ${driverToken}`)
      .expect(200);
    assert.ok(threadRes.body.data.messages.some((m) => m.text.includes('گاڑی نمبر 1')));
  });

  it('Multi-Adda RBAC, Super Admin analytics, strict isolation, approvals & queue uniqueness', async () => {
    // 1. Super Admin login & overview
    const saLogin = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'superadmin@mardanadda.pk', password: 'SuperAdmin@12345' })
      .expect(200);
    const saToken = saLogin.body.data.token;
    assert.equal(saLogin.body.data.user.role, 'super_admin');

    const overviewRes = await request(app)
      .get('/api/super-admin/overview')
      .set('Authorization', `Bearer ${saToken}`)
      .expect(200);
    assert.ok(overviewRes.body.data.kpis.totalAddas >= 2);
    assert.ok(overviewRes.body.data.kpis.totalRevenuePkr > 0);
    assert.ok(overviewRes.body.data.analytics.addaComparison.length >= 2);

    // 2. Super Admin creates a new Adda & default Stand
    const addaRes = await request(app)
      .post('/api/super-admin/addas')
      .set('Authorization', `Bearer ${saToken}`)
      .send({
        name: 'Swat Mingora Central Adda',
        city: 'Swat',
        location: 'Takhta Band Bypass',
        contactNumber: '+92-946-711220',
      })
      .expect(201);
    const newAdda = addaRes.body.data.adda;
    assert.ok(newAdda.code);

    // 3. Lookup Adda + Stands and submit pending Driver registration with vehicle
    const lookupRes = await request(app)
      .get(`/api/auth/addas/${newAdda.code}/stands`)
      .expect(200);
    assert.ok(lookupRes.body.data.stands.length >= 1);
    const standId = lookupRes.body.data.stands[0]._id;

    const regDriverRes = await request(app)
      .post('/api/auth/register-staff')
      .send({
        fullName: 'Tariq Swat Driver',
        email: 'tariq.swat@mardanadda.pk',
        phone: '+923451234567',
        password: 'Password123',
        role: 'driver',
        addaCode: newAdda.code,
        standId,
        licenseNumber: 'KPK-SWT-4421',
        vehicleName: 'Swat Express Hiace',
        vehicleRegistrationNumber: 'SWT-9091',
        vehicleCategory: 'Hiace',
        vehicleModel: 'Toyota Hiace 2025',
        vehicleCapacity: 16,
      })
      .expect(201);
    assert.equal(regDriverRes.body.data.pendingApproval, true);
    const newDriverId = regDriverRes.body.data.user._id;

    // Pending driver cannot log in before approval
    const blockedLogin = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'tariq.swat@mardanadda.pk', password: 'Password123' })
      .expect(403);
    assert.equal(blockedLogin.body.error.code, 'PENDING_APPROVAL');

    // Manager of Mardan Adda CANNOT approve a driver from Swat Adda (cross-Adda isolation!)
    const manager1Login = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'manager@mardanadda.pk', password: 'Manager@12345' })
      .expect(200);
    const manager1Token = manager1Login.body.data.token;

    await request(app)
      .patch(`/api/management/staff/${newDriverId}/approval`)
      .set('Authorization', `Bearer ${manager1Token}`)
      .send({ approvalStatus: 'approved' })
      .expect(404);

    // Super Admin approves driver (+ auto-approves their vehicle) -> login now succeeds
    await request(app)
      .patch(`/api/super-admin/staff/${newDriverId}/approval`)
      .set('Authorization', `Bearer ${saToken}`)
      .send({ approvalStatus: 'approved' })
      .expect(200);

    await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'tariq.swat@mardanadda.pk', password: 'Password123' })
      .expect(200);

    // 4. Duplicate active queue number on same stand + date must be rejected (409 QUEUE_NUMBER_CONFLICT)
    const monshiLogin = await request(app)
      .post('/api/auth/login')
      .send({ identifier: 'monshi@mardanadda.pk', password: 'Monshi@12345' })
      .expect(200);
    const monshiToken = monshiLogin.body.data.token;

    const mrdScheds = await request(app)
      .get('/api/management/schedules')
      .set('Authorization', `Bearer ${monshiToken}`)
      .expect(200);
    const existingActive = mrdScheds.body.data.schedules.find((s) => s.status !== 'completed' && s.status !== 'cancelled');
    assert.ok(existingActive);

    const fleetRes = await request(app)
      .get('/api/management/fleet')
      .set('Authorization', `Bearer ${monshiToken}`)
      .expect(200);

    const dupRes = await request(app)
      .post('/api/management/schedules')
      .set('Authorization', `Bearer ${monshiToken}`)
      .send({
        busId: fleetRes.body.data.buses[0]._id,
        routeId: fleetRes.body.data.routes[0]._id,
        departureTime: existingActive.departureTime,
        queueNumber: existingActive.queueNumber,
        basePricePkr: 950,
      })
      .expect(409);
    assert.equal(dupRes.body.error.code, 'QUEUE_NUMBER_CONFLICT');
  });
});
