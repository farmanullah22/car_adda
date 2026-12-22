const { MongoMemoryServer } = require('mongodb-memory-server');
const app = require('./app');
const env = require('./config/env');
const { connectDB } = require('./config/db');
const { seedDatabase } = require('./seeds/seed');
const { releaseExpiredReservations } = require('./services/bookingCleanupService');

async function startInMemoryDev() {
  const mongod = await MongoMemoryServer.create();
  const uri = mongod.getUri();
  await connectDB(uri);
  console.log('[DevMemory] Connected to local in-memory MongoDB:', uri);

  const summary = await seedDatabase({ clearExisting: false });
  console.log('[DevMemory] Seeded demo data:', summary);

  setInterval(() => {
    releaseExpiredReservations().catch(() => {});
  }, 5 * 60 * 1000);

  const server = app.listen(env.port, () => {
    console.log(`[DevMemory] Mardan Adda API running on http://localhost:${env.port}`);
  });

  const shutdown = async () => {
    server.close();
    await mongod.stop();
    process.exit(0);
  };
  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);
}

startInMemoryDev().catch((err) => {
  console.error('[DevMemory Error]', err);
  process.exit(1);
});
