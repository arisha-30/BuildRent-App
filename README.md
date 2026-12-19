BuildRent — Construction Equipment Rental App
BuildRent is a full-stack equipment rental application that connects customers who need construction machinery with vendors who rent it out. The platform streamlines equipment discovery, rental requests, inventory management and booking tracking through a role-based Flutter interface and a REST API backed by PostgreSQL.
Overview
BuildRent provides two connected experiences: customers can discover equipment and request rentals, while vendors can manage listings, approve requests, track active rentals and control equipment availability. Rental prices are calculated in Pakistani rupees (PKR) using daily rates.
Features
Customer
- Register and sign in with a customer account.
- Browse construction equipment by city, category and search criteria.
- View equipment specifications, condition, location, availability and daily rental prices.
- Save equipment to a favorites list within the app session.
- Select rental dates, review the estimated total and submit a booking request.
- View booking details, track rental status and cancel eligible bookings.
- View account details and booking summaries.
Vendor
- Register and sign in with a vendor account.
- View a dashboard with equipment counts, pending requests, active rentals and recent bookings.
- Add, edit and manage equipment listings and their availability.
- Review rental requests and approve or reject them.
- Manage equipment handover, active rentals and completed returns.
- View rental history and manage blocked dates through an availability calendar.
Shared Functionality
- Role-based navigation and access control.
- REST API integration for authentication, catalog, bookings and vendor management.
- Access and refresh token handling with authenticated requests.
- Server-side validation of rental dates, availability and pricing.
- Booking history that preserves agreed prices and equipment details.
- Light and dark themes with locally saved theme preferences.
Technology Stack
Layer	Technologies
Frontend:	Flutter, Dart, GetX, Material Design
API communication:	Dart HTTP package, JSON, REST
Backend:	Node.js 22+, Express 5
Database:	PostgreSQL, Sequelize 6, Sequelize CLI
Authentication:	JWT access tokens, rotating refresh tokens, bcrypt
API validation and protection:	Zod, Helmet, CORS, Express Rate Limit
Additional frontend dependencies:	Firebase Core, Flutter Map, Geolocator, LatLong2, URL Launcher, SharedPreferences
API testing:	Node.js test runner, Supertest, Postman, Newman
The Flutter application handles the user interface, state management and HTTP requests. The Express API authenticates users, enforces role and ownership rules, validates booking operations and stores shared application data in PostgreSQL.

Firebase Core is initialized by the frontend, but the current account and rental workflows communicate with the Express API rather than using Firebase as their primary database or authentication provider.
Project Structure
BuildRent-App/
├── build_rent_proj/             # Flutter frontend
│   ├── android/
│   ├── web/
│   ├── assets/images/
│   ├── lib/
│   │   ├── app/                 # Application theme
│   │   ├── constants/           # API URLs, colors and assets
│   │   ├── controllers/         # GetX state and API operations
│   │   ├── model/               # Application data models
│   │   ├── view/                # Customer and vendor screens
│   │   ├── widgets/             # Reusable UI components
│   │   └── main.dart
│   ├── pubspec.yaml
│   └── README.md
├── build_rent_backend/          # Express REST API
│   ├── src/
│   │   ├── config/
│   │   ├── controllers/
│   │   ├── middleware/
│   │   ├── models/
│   │   ├── routes/
│   │   ├── services/
│   │   ├── utils/
│   │   └── validators/
│   ├── migrations/
│   ├── seeders/
│   ├── scripts/
│   ├── tests/
│   ├── docs/
│   ├── postman/
│   ├── .env.example
│   ├── package.json
│   └── README.md
└── README.md
Getting Started
Prerequisites
- Git
- Flutter SDK with Dart compatible with the frontend's SDK constraint (^3.14.0)
- Node.js 22 or later and npm
- A running PostgreSQL server and a database role with appropriate permissions
- Chrome, an Android emulator or an Android device
- Firebase configuration for the selected frontend platform (the app initializes Firebase Core at startup)
1. Clone the repository
git clone https://github.com/arisha-30/BuildRent-App.git
cd BuildRent-App
2. Start the backend
cd build_rent_backend
npm ci
Copy .env.example to .env (PowerShell):
Copy-Item .env.example .env
On Linux or macOS, use cp .env.example .env instead.

Edit .env to configure PostgreSQL, the API server and authentication secrets. The current local database configuration uses:
Setting	Local development value
HOST:	127.0.0.1
PORT:	3000
DB_HOST:	127.0.0.1
DB_PORT:	5432
DB_NAME:	build_rent_dev
DB_SCHEMA:	buildrent
DB_TEST_NAME:	build_rent_api_test_db
DB_USER, DB_PASSWORD:	Your PostgreSQL credentials
ACCESS_TOKEN_SECRET:	A random secret of at least 48 characters
CORS_ORIGINS:	Comma-separated permitted web frontend origins
Update any database connection URL in the template to match these settings. Keep all other required environment variables consistent with .env.example.

For a fresh development database, initialize the schema and optionally load sample data:
npm run db:create
npm run migrate
npm run seed
npm start
The database creation command requires suitable PostgreSQL permissions. If the database has already been provisioned, skip database creation. For an existing migrated and seeded database, start the backend with npm start.
The current setup uses an existing PostgreSQL server on port 5432. Do not run the historical db:local helper unless intentionally configuring a separate database cluster.

The backend runs at http://localhost:3000. Verify the API is reachable using:
- GET /health — server health
- GET /ready — database connectivity
- /api/v1 — versioned application endpoints
3. Connect and run the Flutter frontend
Open another terminal from the repository root:
cd build_rent_proj
flutter pub get
Open [lib/constants/api_constants.dart](build_rent_proj/lib/constants/api_constants.dart) inside the frontend and update serverUrl to your running backend address.

For local Chrome development:
static const String serverUrl = 'http://localhost:3000';
Keep the existing baseUrl definition, which appends /api/v1.

Add the Flutter web origin to the backend's CORS_ORIGINS environment variable. For example, add http://localhost:8080 and restart the API, then run:
flutter run -d chrome --web-port=8080
For Android emulators, use http://10.0.2.2:3000 where supported. For physical devices, use a reachable LAN or HTTPS API address and configure the backend bind address and network access appropriately. Local HTTP on Android may require a development-only cleartext traffic configuration.

The repository currently points to an ngrok HTTPS URL. To use an ngrok tunnel instead of a local URL, start the backend, open a tunnel to port 3000 and update serverUrl with the current tunnel address.

For an Android device or emulator, the standard command is:
flutter run
REST API Overview
Application endpoints are relative to /api/v1.
Module	Method and endpoint
Authentication	POST /auth/register, POST /auth/login, POST /auth/refresh, POST /auth/logout
Current account	GET /auth/me
Equipment catalog	GET /equipment, GET /equipment/:id
Customer bookings	GET /customer/bookings, POST /customer/bookings
Booking details and cancellation	GET /customer/bookings/:id, POST /customer/bookings/:id/cancel
Vendor dashboard	GET /vendor/dashboard
Vendor inventory	GET /vendor/equipment, POST /vendor/equipment, GET /vendor/equipment/:id, PATCH /vendor/equipment/:id
Inventory archive (backend)	POST /vendor/equipment/:id/archive
Vendor bookings	GET /vendor/bookings, GET /vendor/bookings/:id, PATCH /vendor/bookings/:id/status
Availability	GET /vendor/equipment/:id/blocks, POST /vendor/equipment/:id/blocks, DELETE /vendor/equipment/:id/blocks/:blockId
Protected endpoints require an Authorization: Bearer <accessToken> header. The Flutter authentication controller refreshes expired access tokens and retries eligible unauthorized requests.
A pending booking does not reserve equipment until it is approved. The API checks availability and rejects conflicting confirmed or active rentals and blocked dates. The booking total is calculated using inclusive rental days:

Total rental amount = Daily rate × (End date − Start date + 1 day)
Database
Table	Purpose
accounts	Customer and vendor accounts
equipment	Vendor-owned equipment listings
bookings	Rental requests, pricing snapshots and booking status
availability_blocks	Dates on which equipment cannot be booked
refresh_sessions	Refresh token sessions and revocation records
The backend uses migrations, database constraints and transactional locking to protect booking consistency and prevent conflicting approvals. Development seed data provides equipment and example customer/vendor accounts; see the backend documentation for the demo setup.
Testing and Build
Backend (configure the separate test database first):
cd build_rent_backend
npm test
The backend also includes a Postman collection and environment in [postman/](build_rent_backend/postman/). Follow the backend README before running the collection, because it creates demonstration records.

Frontend (from the frontend directory):
flutter analyze
flutter build web
Documentation
- [Frontend README](build_rent_proj/README.md)
- [Backend README](build_rent_backend/README.md)
- [API integration guide](build_rent_backend/Integration%20guide.md)
- [Backend documentation](build_rent_backend/docs/)
- [Postman collection](build_rent_backend/postman/collections.json)
The component READMEs contain older implementation notes. For frontend integration, refer to the current controllers and API constants; for local database setup, follow the current PostgreSQL configuration above rather than the retired cluster instructions.
Current Scope
The repository contains source-level integration for the main customer and vendor workflows. The live availability of the configured API tunnel depends on the running backend. Password recovery is currently a demo OTP interface, not a real password-reset service. Online payments, reviews, messaging and notifications are outside the current backend scope.

Keep .env, private credentials and production tokens out of version control. Use dedicated development accounts and never reuse seeded passwords in production.
