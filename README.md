# Car Adda — Premium Bus & Car Booking Platform

A full-stack **Bus & Car Booking Application** featuring a **Flutter (Material 3 + Riverpod + Dio)** mobile frontend and a **Node.js + Express + MongoDB (Mongoose)** REST API backend.

## Project Structure
- `backend/` — Node.js REST API, Mongoose models, atomic seat locking, car overlap detection, JWT auth, RBAC, and Pakistan-based PKR demo seed data.
- `mobile/` — Flutter mobile app with light/dark mode, onboarding, authentication, home dashboard, bus search & interactive Sleeper/Standard seat maps, car rentals (with-driver & self-drive), payment architecture, QR + PDF e-tickets, favorites, notifications, and profile/settings.

## Quick Start

### 1. Start the Backend (`backend/`)
```bash
cd backend
cp .env.example .env
# Set MONGO_URI (local MongoDB or MongoDB Atlas) and JWT_SECRET in .env
npm install
npm run seed
npm run dev
```
Run backend automated tests (uses `mongodb-memory-server`):
```bash
npm test
```

### 2. Run the Flutter Mobile App (`mobile/`)
```bash
cd mobile
flutter pub get
flutter analyze
flutter test
flutter run
```
- **Android Emulator** defaults to `http://10.0.2.2:5000/api`.
- **iOS Simulator / Desktop / Web** defaults to `http://localhost:5000/api`.
- For a **physical phone**, open **Settings → Backend REST API URL** inside the app and set `http://<YOUR_PC_LAN_IP>:5000/api`.

## Seeded Demo Accounts
- **Customer**: `demo@caradda.pk` / `Demo@12345`
- **Admin**: `admin@caradda.pk` / `Admin@12345`
