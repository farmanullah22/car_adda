# Car Adda Backend (Node.js + Express + MongoDB)

REST API backend for the **Car Adda** Bus & Car Booking Mobile Application.

## Features
- **JWT Authentication & RBAC**: Register, login (email or phone), forgot-password OTP flow, role-based access (`customer`, `admin`).
- **Bus Booking Engine**: Multi-company buses (Sleeper, Luxury, Executive, Standard), Pakistan motorway & valley routes, interactive upper/lower sleeper & standard seat maps, atomic seat locking with replica-set transaction + standalone MongoDB fallback, unpaid hold expiration, and cancellation policies.
- **Car Booking Engine**: Economy, Sedan, SUV, Luxury, and Family vehicles; with-driver and self-drive eligibility checks; date-overlap conflict prevention.
- **Honest Payment Architecture**: Supports `cash_counter` reservations and payment intents for `card`, `easypaisa`, and `jazzcash` (`awaiting_gateway` status until live merchant credentials are integrated).
- **PKR Pricing & Seed Data**: Pre-configured demo data for Peshawar ↔ Islamabad, Islamabad ↔ Lahore, Peshawar ↔ Lahore, Peshawar ↔ Swat, and Lahore ↔ Islamabad routes.

## Setup Instructions
1. Copy `.env.example` to `.env` and set your `MONGO_URI` and a strong `JWT_SECRET`:
   ```bash
   cp .env.example .env
   ```
2. Install dependencies:
   ```bash
   npm install
   ```
3. Seed demo data (optional `--fresh` flag clears existing collections first):
   ```bash
   npm run seed
   ```
4. Start the server:
   ```bash
   npm run dev
   ```
5. Run automated integration tests (uses in-memory MongoDB):
   ```bash
   npm test
   ```

## Demo Accounts (Seeded)
- **Customer**: `demo@caradda.pk` / `Demo@12345`
- **Admin**: `admin@caradda.pk` / `Admin@12345`
