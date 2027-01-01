# Software Requirements Specification (SRS)
## Mardan Adda Transport Management & Bus/Car Booking System (`car_adda`)

**Version:** 2.0  
**Repository:** `https://github.com/farmanullah22/car_adda`  
**Currency:** PKR (Pakistani Rupee)  
**Languages Supported (Mobile UI):** Urdu (`ur`, RTL) & English (`en`, LTR)

---

## 1. Introduction

### 1.1 Purpose
This Software Requirements Specification (SRS) defines the complete functional, architectural, data, API, and non-functional requirements for the **Mardan Adda Transport Management & Bus/Car Booking Platform** (`backend/` and `mobile/`). It serves as the authoritative reference for developers, QA engineers, terminal managers, and stakeholders.

### 1.2 Scope
The platform consists of two decoupled applications:
1. **Backend REST API (`backend/`)**: Built with Node.js, Express.js, and MongoDB (Mongoose), providing JWT authentication, role-based access control (RBAC), atomic bus seat reservation, car rental overlap prevention, Urdu/English terminal counter operations, *Bari* (departure queue) management, driver expense & trip settlement tracking, and *Roznamcha* (daily cash closing).
2. **Flutter Mobile Application (`mobile/`)**: Built with Flutter (Material 3, Riverpod, Dio), supporting responsive layouts (mobile bottom navigation + tablet/desktop navigation rail), full Urdu RTL and English LTR localization, light/dark themes, interactive sleeper & standard seat maps, QR & PDF e-tickets, role-tailored operational dashboards (`manager`, `monshi`, `driver`), and an offline demo preview fallback.

### 1.3 Domain Terminology
| Term | Meaning in System |
| :--- | :--- |
| **Adda (اڈہ)** | Central bus/coach terminal and dispatch hub (e.g., Mardan General Bus Adda). |
| **Manager (منیجر)** | Terminal supervisor overseeing fleet, staff, schedules, expense approvals, settlements, and daily closing verification. |
| **Monshi (منشی)** | Counter clerk managing the departure queue (*Bari*), issuing counter tickets (*Parchi*), collecting cash, and submitting the daily *Roznamcha*. |
| **Driver (ڈرائیور)** | Assigned vehicle operator viewing trips, checking passenger manifests, updating trip status, and logging trip expenses. |
| **Bari / Queue (باری نمبر)** | Sequential dispatch queue number (`queueNumber`) assigned to a scheduled departure. |
| **Roznamcha (روزنامچہ)** | End-of-day financial closing record (`DailyClosing`) reconciling bus/car collections, Adda commission, approved expenses, and physical cash counted. |
| **Hisab / Settlement (حساب)** | Per-trip financial reconciliation (`TripSettlement`) calculating gross fare, Adda commission, approved driver expenses, and net driver payout. |

---

## 2. Overall Description

### 2.1 User Roles & Access Control (RBAC)
The `User` model supports five roles (`manager`, `monshi`, `driver`, `admin`, `customer`):

| Role | Primary Workspace | Capabilities |
| :--- | :--- | :--- |
| **Manager / Admin** | Dashboard, Fleet, Staff, Hisab, Profile | Full KPI analytics, create/manage buses, routes, schedules, cars, staff accounts, approve/reject expenses, verify *Roznamcha*, settle driver trips, manage `/api/admin` & `/api/management`. |
| **Monshi** | Queue (*Bari*), Counter Booking, Bookings, Profile | View/update departure queue status, book counter seats/cars, settle counter payments, submit daily *Roznamcha*, view/settle trip accounts. |
| **Driver** | My Trips, Expenses, Profile | View assigned trips, inspect passenger manifest per schedule, update trip status (`scheduled` → `boarding` → `departed` → `completed`), log fuel/toll/maintenance/food expenses, view settlements. |
| **Customer** | Booking APIs & Customer Flows | Search buses/cars, select seats, book one-way/round-trip buses or cars (with-driver / self-drive), manage favorites, view bookings/notifications, cancel eligible bookings. |

### 2.2 Technology Stack

#### Mobile Application (`mobile/`)
- **Framework**: Flutter (stable SDK `^3.13.3` Dart constraint, Material 3)
- **State Management**: `flutter_riverpod` (`^2.6.1`)
- **Networking**: `dio` (`^5.7.0`) with JWT auth interceptor and `DemoPreviewService` offline fallback
- **Local Storage**: `flutter_secure_storage` (`^9.2.2`) for JWT & remembered credentials; `shared_preferences` (`^2.3.3`) for theme, language (`ur`/`en`), onboarding flag, and custom API URL
- **Typography & UI**: `google_fonts` (`^6.2.1`), `shimmer` (`^3.0.0`), `cached_network_image` (`^3.4.1`)
- **Ticketing & Utilities**: `qr_flutter` (`^4.1.0`), `pdf` (`^3.11.1`), `printing` (`^5.13.4`), `share_plus` (`^10.1.3`), `intl` (`^0.20.2`), `image_picker` (`^1.1.2`), `url_launcher` (`^6.3.1`)

#### Backend (`backend/`)
- **Runtime & Framework**: Node.js, Express.js (`^4.21.1`)
- **Database**: MongoDB with Mongoose (`^8.8.0`) + `mongodb-memory-server` (`^10.1.2`) for persistent WiredTiger local dev (`backend/.data/mongodb`) and automated integration tests
- **Security & Middleware**: `jsonwebtoken` (`^9.0.2`), `bcryptjs` (`^2.4.3`), `helmet` (`^8.0.0`), `cors` (`^2.8.5`), `express-rate-limit` (`^7.4.1`), `express-validator` (`^7.2.0`), `multer` (`^1.4.5-lts.1`), `morgan` (`^1.10.0`), `dotenv` (`^16.4.5`), `uuid` (`^10.0.0`)

---

## 3. System Architecture & Folder Structure

```text
car_adda/
├── .gitignore
├── README.md
├── SRS.md
├── backend/
│   ├── .env.example
│   ├── package.json
│   ├── README.md
│   ├── uploads/                    # Multer uploaded vehicle & avatar images
│   ├── tests/
│   │   └── api.test.js             # Automated Node test runner + Supertest + MongoMemoryServer
│   └── src/
│       ├── app.js                  # Express middleware, static /uploads, /api routes, error handler
│       ├── server.js               # Standard MongoDB startup + expired hold cleanup interval
│       ├── devMemoryServer.js      # Local WiredTiger / in-memory MongoDB runner + auto-seeding
│       ├── config/                 # env.js, db.js (replica-set transaction detection)
│       ├── controllers/            # auth, user, bus, car, booking, favorite, notification, management, admin
│       ├── middleware/             # authMiddleware (protect, requireRole), errorMiddleware, rateLimiters, uploadMiddleware
│       ├── models/                 # 16 Mongoose schemas
│       ├── routes/                 # 9 Express route modules
│       ├── seeds/                  # seed.js (Mardan Adda & Pakistan demo routes, staff, fleet)
│       ├── services/               # busBookingService, carBookingService, seatGeneratorService, bookingCleanupService
│       ├── utils/                  # appError, asyncHandler, bookingUtils (PKR math, codes, OTP)
│       └── validators/             # validateRequest, authValidators, bookingValidators
└── mobile/
    ├── pubspec.yaml
    ├── assets/images/              # Bundled bus, car, and destination photography (.jpg)
    ├── test/widget_test.dart       # Unit, responsive layout (320px/1280px), and widget tests
    └── lib/
        ├── main.dart               # MardanAddaApp (theme, RTL/LTR Directionality, ProviderScope)
        ├── core/
        │   ├── constants/          # app_colors.dart, api_constants.dart
        │   ├── localization/       # app_strings.dart (Urdu & English bilingual dictionary)
        │   ├── models/             # travel_models.dart
        │   ├── network/            # dio_client.dart, storage_service.dart, demo_preview_data.dart
        │   ├── providers/          # app_providers.dart (auth, theme, language, API base URL)
        │   ├── routes/             # app_routes.dart
        │   ├── theme/              # app_theme.dart (Light/Dark Material 3 + Urdu/English fonts)
        │   ├── utils/              # formatters.dart (PKR, durations, asset mapping)
        │   └── widgets/            # app_widgets.dart, responsive_layout.dart
        └── features/
            ├── splash/             # Animated splash & session bootstrap
            ├── onboarding/         # 3-slide travel introduction
            ├── authentication/     # Login, Signup, Forgot Password + OTP Reset
            ├── home/               # MainShellScreen (role-based tabs), HomeScreen, ExploreScreen
            ├── management/         # Manager, Monshi & Driver screens + Riverpod providers
            ├── buses/              # Bus search, details, sleeper/coach seat maps, passenger info, summary
            ├── cars/               # Car search, details, with-driver/self-drive booking
            ├── bookings/           # Payment selection, QR/PDF ticket confirmation, My Bookings
            ├── favorites/          # Saved buses & cars
            ├── notifications/      # Notification center & read status
            └── profile/            # Profile, Edit Profile, History, Payment Methods, Settings, Legal
```

---

## 4. Functional Requirements

### 4.1 Authentication & Localization (`FR-1`)
- **FR-1.1**: Users shall sign in using either email or phone number (`identifier`) plus password (`POST /api/auth/login`).
- **FR-1.2**: Users shall register accounts with full name, email, phone number, city, and password (`POST /api/auth/register`), hashed via `bcryptjs` (12 salt rounds).
- **FR-1.3**: Users shall reset forgotten passwords via a 3-step 6-digit OTP workflow (`forgot-password` → `verify-otp` → `reset-password`) with 10-minute OTP expiration.
- **FR-1.4**: Authentication tokens (JWT) shall be stored securely via `FlutterSecureStorage`; optional "Remember me" shall persist the user's identifier.
- **FR-1.5**: The mobile app shall dynamically switch between Urdu (`ur`, `TextDirection.rtl`) and English (`en`, `TextDirection.ltr`) at runtime.
- **FR-1.6**: When the backend is unreachable on mobile and the user signs in with seeded demo credentials, `DioClient` may activate `DemoPreviewService` for offline UI preview without affecting live API behavior when reachable.

### 4.2 Role-Based Terminal Management (`FR-2`)
- **FR-2.1 (Manager Dashboard)**: Display real-time operational KPIs (`GET /api/management/dashboard`), fleet status, and pending approvals.
- **FR-2.2 (Staff Management)**: Managers can list staff, create new `manager`, `monshi`, or `driver` accounts (`POST /api/management/staff`), and activate/deactivate staff (`PATCH /api/management/staff/:id/toggle`).
- **FR-2.3 (Fleet & Schedule Management)**: Managers can create buses, routes, cars, and scheduled departures (`POST /api/management/schedules`), which automatically generate seat inventory (`BusSeat`) via `seatGeneratorService`.
- **FR-2.4 (Monshi Queue & Counter Operations)**: Monshis can view the departure *Bari* queue (`GET /api/management/schedules`), issue counter bus/car bookings, and settle pending counter payments (`PUT /api/management/bookings/:id/settle`).
- **FR-2.5 (Driver Trip & Manifest Operations)**: Drivers can view assigned schedules (`GET /api/management/driver/trips`), open the passenger seat manifest (`GET /api/management/driver/trips/:scheduleId/manifest`), and update departure status (`scheduled`, `boarding`, `departed`, `completed`, `cancelled`).
- **FR-2.6 (Trip Expenses)**: Drivers and managers can log trip expenses (`fuel`, `toll`, `maintenance`, `food`, `other`), and managers can approve or reject expenses (`PATCH /api/management/expenses/:id/status`).
- **FR-2.7 (Roznamcha — Daily Closing)**: Monshis/managers can compute and submit daily cash closings (`POST /api/management/roznamcha`) capturing bus revenue, car revenue, Adda commission, approved expenses, net cash handover, physical cash counted, and variance; managers verify closings (`PATCH /api/management/roznamcha/:id/verify`).
- **FR-2.8 (Trip Settlements — Hisab)**: Managers/monshis can settle completed trips (`POST /api/management/settlements`), computing gross fare, Adda commission, approved driver expenses, and net driver payout (`TripSettlement`).

### 4.3 Bus Booking Module (`FR-3`)
- **FR-3.1**: Search available schedules by origin city, destination city, travel date, passenger count, bus type (`Sleeper`, `Luxury`, `Executive`, `Standard`), and sort order (`departure`, `price_asc`, `price_desc`).
- **FR-3.2**: Display bus details including company info, terminals, duration, amenities (`Wi-Fi`, `AC`, `Charging`, `Blanket`, `Food`, `Entertainment`), cancellation policy, and user reviews.
- **FR-3.3**: Render interactive seat maps (`GET /api/buses/:id/seats`):
  - **Sleeper (`sleeper_2x1`)**: Lower (`L`) and Upper (`U`) deck tabs with Single (`single_sleeper`) and Double (`double_sleeper`) berths.
  - **Coach (`standard_2x2` / `luxury_2x1`)**: Window and aisle seats with driver header and row aisle spacing.
  - Visual states: `available`, `selected`, `held`/`booked`.
- **FR-3.4**: Collect passenger details (name, age, gender, seat number, contact phone, email) and compute server-side itemized totals (`subtotalPkr`, `taxPkr` at 5%, `serviceChargePkr`, `totalPkr`).
- **FR-3.5**: Support one-way and round-trip bus bookings (`tripType: 'one_way' | 'round_trip'`).
- **FR-3.6**: **Duplicate Seat Prevention**: Seat locking in `busBookingService` uses MongoDB transactions when replica sets are supported and atomic conditional `BusSeat.updateMany` (`status: 'available'`) with rollback on standalone MongoDB, returning `409 SEAT_ALREADY_BOOKED` on contention.
- **FR-3.7**: **Unpaid Hold Expiration**: Unpaid digital-payment seat holds expire automatically after `BOOKING_HOLD_MINUTES` (default 15 minutes) via `bookingCleanupService`.

### 4.4 Car Rental Module (`FR-4`)
- **FR-4.1**: Search and filter vehicles by city, category (`Economy`, `Sedan`, `SUV`, `Luxury`, `Family`), transmission (`Automatic`, `Manual`), driver availability, max price in PKR, and pickup/return dates.
- **FR-4.2**: Enforce vehicle eligibility rules on the server:
  - Reject with-driver booking if `car.driverAvailable === false`.
  - Reject self-drive booking if `car.selfDriveEligible === false`.
  - Require CNIC and driving license numbers for self-drive bookings.
- **FR-4.3**: Prevent double-booking of the same car across overlapping active date ranges (`409 CAR_DATE_CONFLICT`).
- **FR-4.4**: Calculate server-side rental days (`daysCount >= 1`), vehicle base cost, optional driver fee (`driverFeePerDayPkr * daysCount`), 5% tax, and service charge (`PKR 250`).

### 4.5 Payments, E-Tickets & Cancellations (`FR-5`)
- **FR-5.1**: Support four payment channels: `cash_counter`, `easypaisa`, `jazzcash`, and `card`.
- **FR-5.2**: `cash_counter` immediately confirms the booking with `paymentStatus: 'pending_counter'`. Digital channels (`card`, `easypaisa`, `jazzcash`) create an honest `pending_payment` / `awaiting_gateway` hold until live merchant credentials are integrated (never fabricating successful live charges).
- **FR-5.3**: Generate booking confirmation tickets containing a unique `bookingCode` (`BUS-...` / `CAR-...`), scannable QR code (`qr_flutter`), PDF ticket export (`pdf` + `printing`), and native share (`share_plus`).
- **FR-5.4**: Allow viewing bookings across `Upcoming`, `Completed`, and `Cancelled` tabs and cancelling active bookings with policy-based refund eligibility (>=12h: 100%, 4–12h: 50%, <4h: 0%) and automatic seat release.

### 4.6 Favorites, Notifications, Profile & Settings (`FR-6`)
- **FR-6.1**: Bookmark/unbookmark buses and cars (`POST /api/favorites`, `GET /api/favorites`, `DELETE /api/favorites/:id`).
- **FR-6.2**: Receive automated booking/cancellation/system notifications (`GET /api/notifications`, mark single or all as read).
- **FR-6.3**: View and edit user profile (name, phone, city, avatar upload via `multer`), view travel history, inspect payment methods, deactivate account (`DELETE /api/users/account`), toggle light/dark mode, switch Urdu/English language, and configure the Backend REST API URL at runtime.

---

## 5. Database Design (MongoDB / Mongoose Models)

The backend defines **16 Mongoose models** in `backend/src/models/`:

1. **`User`**: `fullName`, `email`, `phone`, `passwordHash`, `role` (`manager`, `driver`, `monshi`, `admin`, `customer`), `licenseNumber`, `assignedVehicle`, `city`, `avatarUrl`, `cnicLast4`, `isActive`, `otpCodeHash`, `otpExpiresAt`, `savedPaymentMethods`.
2. **`BusCompany`**: `name`, `code`, `logoUrl`, `description`, `contactPhone`, `contactEmail`, `headquartersCity`, `rating`, `isDemo`, `isActive`.
3. **`Bus`**: `company` (ref `BusCompany`), `name`, `registrationNumber`, `busType` (`Sleeper`, `Luxury`, `Standard`, `Executive`), `layoutType` (`sleeper_2x1`, `standard_2x2`, `luxury_2x1`), `totalSeats`, `amenities`, `images`, `primaryImage`, `cancellationPolicy`, `rating`, `reviewCount`.
4. **`BusRoute`**: `originCity`, `destinationCity` (unique compound index), `originTerminal`, `destinationTerminal`, `distanceKm`, `estimatedDurationMinutes`, `stops`, `originCoords`, `destinationCoords`.
5. **`BusSchedule`**: `bus`, `route`, `driver`, `monshi`, `queueNumber`, `addaCommissionPkr`, `departureTime`, `arrivalTime`, `basePricePkr`, `sleeperUpperMultiplier`, `sleeperDoubleMultiplier`, `taxRate`, `serviceChargePkr`, `status` (`scheduled`, `boarding`, `departed`, `completed`, `cancelled`), `isFeatured`.
6. **`BusSeat`**: `schedule`, `seatNumber` (unique per schedule), `deck` (`lower`, `upper`), `seatType` (`single_sleeper`, `double_sleeper`, `window`, `aisle`), `row`, `column`, `pricePkr`, `status` (`available`, `held`, `booked`), `heldUntil`, `bookedByBooking`.
7. **`Car`**: `name`, `brand`, `model`, `year`, `registrationNumber`, `category` (`Economy`, `Sedan`, `SUV`, `Luxury`, `Family`), `transmission`, `fuelType`, `passengerCapacity`, `luggageCapacity`, `acAvailable`, `pricePerDayPkr`, `driverAvailable`, `selfDriveEligible`, `driverFeePerDayPkr`, `city`, `images`, `primaryImage`, `includedServices`, `specs`, `termsAndConditions`, `rating`, `isAvailable`.
8. **`BusBooking`**: `bookingCode`, `user`, `schedule`, `returnSchedule`, `tripType`, `seatIds`, `seatNumbers`, `returnSeatIds`, `returnSeatNumbers`, `passengers`, `contactName`, `contactPhone`, `contactEmail`, `boardingPoint`, `droppingPoint`, `subtotalPkr`, `taxPkr`, `serviceChargePkr`, `totalPkr`, `status`, `paymentMethod`, `paymentStatus`, `expiresAt`, `qrPayload`, `cancellationReason`, `refundAmountPkr`.
9. **`CarBooking`**: `bookingCode`, `user`, `car`, `tripType`, `pickupLocation`, `destination`, `pickupDate`, `pickupTime`, `returnDate`, `withDriver`, `customerDetails`, `daysCount`, `basePricePkr`, `driverFeePkr`, `taxPkr`, `serviceChargePkr`, `totalPkr`, `status`, `paymentMethod`, `paymentStatus`, `expiresAt`, `qrPayload`, `cancellationReason`, `refundAmountPkr`.
10. **`Payment`**: `user`, `bookingModel` (`BusBooking`, `CarBooking`), `bookingId`, `bookingCode`, `method`, `amountPkr`, `currency`, `status`, `transactionRef`, `gatewayMessage`, `metadata`.
11. **`Review`**: `user`, `targetType` (`Bus`, `Car`), `targetId`, `rating`, `title`, `comment` (unique per user & target).
12. **`Notification`**: `user`, `title`, `message`, `category` (`booking`, `payment`, `promo`, `system`), `isRead`, `metadata`.
13. **`Favorite`**: `user`, `targetType` (`Bus`, `Car`), `targetId` (unique per user & target).
14. **`TripExpense`**: `driver`, `schedule`, `vehicleLabel`, `category` (`fuel`, `toll`, `maintenance`, `food`, `other`), `amountPkr`, `notes`, `status` (`pending`, `approved`, `rejected`), `loggedBy`.
15. **`DailyClosing`**: `dateKey` (`YYYY-MM-DD`), `closedBy`, `verifiedBy`, `busRevenuePkr`, `carRevenuePkr`, `totalCollectionPkr`, `addaCommissionPkr`, `approvedExpensesPkr`, `netCashHandoverPkr`, `cashCountedPkr`, `variancePkr`, `notes`, `status` (`submitted`, `verified`), `verifiedAt`.
16. **`TripSettlement`**: `schedule` (unique), `driver`, `settledBy`, `grossFarePkr`, `addaCommissionPkr`, `driverExpensesPkr`, `netDriverPayoutPkr`, `notes`, `status` (`pending`, `settled`), `settledAt`.

---

## 6. REST API Specification

Base URL: `http://<host>:5000/api`

| Group | Endpoints | Auth / Role |
| :--- | :--- | :--- |
| **Health** | `GET /api/health` | Public |
| **Auth** | `POST /api/auth/register`, `POST /api/auth/login`, `POST /api/auth/forgot-password`, `POST /api/auth/verify-otp`, `POST /api/auth/reset-password` | Public (rate-limited) |
| **Users** | `GET /api/users/profile`, `PUT /api/users/profile` (multipart avatar), `POST /api/users/payment-methods`, `DELETE /api/users/account` | Authenticated |
| **Buses** | `GET /api/buses`, `GET /api/buses/search`, `GET /api/buses/:id`, `GET /api/buses/:id/seats`, `POST /api/buses/:id/reviews` | Public (`POST` review auth) |
| **Cars** | `GET /api/cars`, `GET /api/cars/search`, `GET /api/cars/:id`, `POST /api/cars/:id/reviews` | Public (`POST` review auth) |
| **Bookings** | `POST /api/bookings/bus`, `GET /api/bookings`, `GET /api/bookings/:id`, `PUT /api/bookings/:id/cancel`, `POST /api/bookings/car`, `GET /api/bookings/car`, `GET /api/bookings/car/:id`, `PUT /api/bookings/car/:id/cancel` | Authenticated |
| **Favorites** | `POST /api/favorites`, `GET /api/favorites`, `DELETE /api/favorites/:id` | Authenticated |
| **Notifications** | `GET /api/notifications`, `PUT /api/notifications/read-all`, `PUT /api/notifications/:id/read` | Authenticated |
| **Management** | `GET /api/management/dashboard`, `/staff` (GET/POST/PATCH), `/fleet`, `/schedules` (GET/POST/PATCH status), `/buses`, `/routes`, `/cars`, `/bookings`, `/bookings/:id/settle`, `/driver/trips`, `/driver/trips/:scheduleId/manifest`, `/expenses` (GET/POST/PATCH), `/roznamcha` (GET/POST/PATCH verify), `/settlements` (GET/POST) | RBAC (`manager`, `monshi`, `driver`, `admin`) |
| **Admin** | `GET /api/admin/stats`, `/companies`, `/buses`, `/routes`, `/schedules`, `/seats/:seatId`, `/cars`, `/bookings`, `/customers`, `/payments`, `/payments/:id/settle` | RBAC (`admin`) |

---

## 7. Non-Functional Requirements

### 7.1 Security (`NFR-1`)
- Passwords and OTP codes shall be hashed using `bcryptjs` and excluded from default Mongoose serialization (`select: false` and `toJSON` transforms).
- API endpoints shall be protected with `helmet`, configurable `cors`, `express-rate-limit` (300 req / 15 min general; 25 req / 15 min auth), and `express-validator` input validation.
- Secrets (`MONGO_URI`, `JWT_SECRET`) shall reside in `.env` and remain excluded from Git via `.gitignore`.
- Uploaded files via `multer` shall be restricted to `image/jpeg`, `image/png`, and `image/webp` up to 5 MB.

### 7.2 Reliability & Concurrency (`NFR-2`)
- Concurrent attempts to reserve the same bus seat on the same schedule shall be serialized atomically, guaranteeing at most one successful booking and `409 Conflict` for competing requests.
- Local development (`npm run dev:memory`) uses WiredTiger disk persistence under `backend/.data/mongodb` (with automatic fallback to ephemeral memory if locked).

### 7.3 Usability & Responsiveness (`NFR-3`)
- Mobile UI shall adapt seamlessly across narrow phones (`320px+`), tablets (`640px+`), and desktop/web viewports (`840px+`) using `ResponsiveCenter`, `NavigationBar` (`< 840px`), `NavigationRail` (`>= 840px`), `FittedBox` seat rows, and `Shimmer` skeleton loaders.
- Palette: Deep Navy (`#10243A`), Royal Blue (`#2563EB`), Golden Accent (`#F5B544`), Light Background (`#F7F9FC`), and Dark Mode (`#0B1623` / `#132337`).

---

## 8. Seeded Demo Data & Verification

### 8.1 Seeded Demo Routes (`backend/src/seeds/seed.js`)
- Mardan ↔ Peshawar, Mardan ↔ Islamabad, Mardan ↔ Swat, Mardan ↔ Lahore
- Peshawar ↔ Islamabad, Islamabad ↔ Lahore, Peshawar ↔ Lahore, Peshawar ↔ Swat, Lahore ↔ Islamabad, Islamabad ↔ Peshawar

### 8.2 Seeded Demo Accounts
| Role | Email | Password |
| :--- | :--- | :--- |
| **Manager** | `manager@mardanadda.pk` | `Manager@12345` |
| **Monshi** | `monshi@mardanadda.pk` | `Monshi@12345` |
| **Driver** | `driver@mardanadda.pk` / `driver2@mardanadda.pk` | `Driver@12345` |
| **Customer (Demo)** | `demo@caradda.pk` | `Demo@12345` |
| **Admin** | `admin@caradda.pk` | `Admin@12345` |

### 8.3 Test & Build Commands
- **Backend Integration Suite**: `cd backend && npm test` (Node test runner + Supertest + `mongodb-memory-server`)
- **Backend Dev Server**: `cd backend && npm run dev:memory` (or `npm run dev` with `MONGO_URI` in `.env`)
- **Flutter Static Analysis & Tests**: `cd mobile && flutter analyze && flutter test`
- **Android APK Build**: `cd mobile && flutter build apk --release`
