const fs = require('fs');
const path = require('path');
const { MongoMemoryServer } = require('mongodb-memory-server');
const app = require('./app');
const env = require('./config/env');
const { connectDB } = require('./config/db');
const { seedDatabase } = require('./seeds/seed');
const { releaseExpiredReservations } = require('./services/bookingCleanupService');
const { initSocketServer } = require('./realtime/socketServer');

async function startPersistentDevServer() {
  let mongod = null;
  const hasExplicitMongoUri =
    Boolean(process.env.MONGO_URI) &&
    process.env.MONGO_URI !== 'mongodb://127.0.0.1:27017/car_adda';

  let uri = env.mongoUri;
  if (!hasExplicitMongoUri) {
    const dbPath = path.resolve(__dirname, '../.data/mongodb');
    fs.mkdirSync(dbPath, { recursive: true });
    try {
      mongod = await MongoMemoryServer.create({
        instance: {
          dbPath,
          storageEngine: 'wiredTiger',
        },
      });
      uri = mongod.getUri();
      console.log('[PersistentMongo] WiredTiger disk storage active at:', dbPath);
    } catch (err) {
      console.warn('[PersistentMongo] Disk DB fallback to ephemeral memory:', err.message);
      mongod = await MongoMemoryServer.create();
      uri = mongod.getUri();
    }
  }

  await connectDB(uri);
  console.log('[DB] Connected to MongoDB:', uri);

  const summary = await seedDatabase({ clearExisting: false });
  console.log('[Seed] Multi-Adda Ready:', {
    addasCount: summary.addasCount,
    standsCount: summary.standsCount,
    busesCount: summary.busesCount,
    routesCount: summary.routesCount,
    carsCount: summary.carsCount,
  });

  setInterval(() => {
    releaseExpiredReservations().catch(() => {});
  }, 5 * 60 * 1000);

  const server = app.listen(env.port, () => {
    console.log(`[Server] Mardan Adda API running on http://localhost:${env.port}`);
  });
  initSocketServer(server);

  const shutdown = async () => {
    server.close();
    if (mongod) await mongod.stop();
    process.exit(0);
  };
  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);
}

startPersistentDevServer().catch((err) => {
  console.error('[Startup Error]', err);
  process.exit(1);
});
