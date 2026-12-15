const mongoose = require('mongoose');
const env = require('./env');

let supportsTransactions = false;

async function detectReplicaSetSupport() {
  try {
    const admin = mongoose.connection.db.admin();
    const hello = await admin.command({ hello: 1 });
    supportsTransactions = Boolean(hello.setName || hello.msg === 'isdbgrid');
  } catch {
    supportsTransactions = false;
  }
  return supportsTransactions;
}

async function connectDB(uri = env.mongoUri) {
  mongoose.set('strictQuery', true);
  const conn = await mongoose.connect(uri, {
    serverSelectionTimeoutMS: 10000,
  });
  await detectReplicaSetSupport();
  return conn;
}

function isTransactionSupported() {
  return supportsTransactions;
}

module.exports = {
  connectDB,
  detectReplicaSetSupport,
  isTransactionSupported,
};
