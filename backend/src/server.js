const app = require('./app');
const env = require('./config/env');
const { connectDB } = require('./config/db');
const { releaseExpiredReservations } = require('./services/bookingCleanupService');

async function startServer() {
  await connectDB();
  console.log('[DB] Connected to MongoDB');

  // Periodically release unpaid expired seat holds every 5 minutes
  setInterval(() => {
    releaseExpiredReservations().catch((err) => {
      console.error('[Cleanup] Failed to release expired holds:', err.message);
    });
  }, 5 * 60 * 1000);

  app.listen(env.port, () => {
    console.log(`[Server] Mardan Adda API running on http://localhost:${env.port} (${env.nodeEnv})`);
  });
}

startServer().catch((err) => {
  console.error('[Startup Error]', err.message);
  process.exit(1);
});
