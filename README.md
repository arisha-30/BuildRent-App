# BuildRent App

**A full-stack construction equipment rental platform built with Flutter, Node.js, Express and PostgreSQL.**

BuildRent connects customers who need construction equipment with vendors who provide rental machinery. It simplifies equipment discovery, rental requests, inventory management and booking tracking through a role-based application backed by a REST API.

## Key Features

### Customer

- Account registration, login, profile viewing and booking summaries.
- Browse equipment using city, category and search filters.
- View equipment details, availability and daily rental prices in PKR.
- Save favorite equipment within the current app session.
- Select rental dates, view estimated costs and submit rental requests.
- Track booking status and cancel eligible bookings.

### Vendor

- Dashboard with equipment statistics, pending requests and active rentals.
- Create and edit equipment listings, prices and availability.
- Review booking requests and approve or reject them.
- Manage equipment handover, active rentals and completed returns.
- View rental history and block or unblock availability dates.

### Shared Functionality

- Role-based authentication and authorization.
- REST API integration with JWT access tokens and rotating refresh tokens.
- Server-side booking validation and overlap prevention.
- Inclusive daily rental pricing and preservation of original booking prices.
- Reactive state management with GetX.
- Light and dark themes with persisted theme preferences.

## Technology Stack

| Layer | Technologies |
| --- | --- |
| Frontend | Flutter, Dart, GetX, Material Design |
| API communication | HTTP, JSON, REST APIs |
| Backend | Node.js, Express.js |
| Database | PostgreSQL, Sequelize ORM |
| Authentication | JWT, refresh tokens, bcrypt |
| Validation and security | Zod, Helmet, CORS, Express Rate Limit |
| Additional frontend tools | Firebase Core, SharedPreferences, Flutter Map, Geolocator |
| Testing | Supertest, Postman, Newman |

## System Architecture

```mermaid
flowchart LR
    C[Customer] --> F[Flutter / GetX]
    V[Vendor] --> F
    F <-->|REST API / JSON| B[Node.js / Express]
    B <-->|Sequelize ORM| D[(PostgreSQL)]
```

The Flutter frontend handles the interface, navigation and application state. It communicates with the Express backend to authenticate users, fetch equipment and manage rentals. PostgreSQL stores accounts, equipment, bookings, availability blocks and refresh sessions.

Firebase Core is initialized by the Flutter app, while account authentication and rental data are handled by the REST API and PostgreSQL. SharedPreferences is used for local theme preferences.

## Project Structure

```text
BuildRent-App/
├── build_rent_proj/          # Flutter frontend
│   ├── lib/
│   │   ├── app/
│   │   ├── constants/
│   │   ├── controllers/
│   │   ├── model/
│   │   ├── view/
│   │   └── widgets/
│   ├── assets/
│   ├── android/
│   ├── web/
│   └── README.md
├── build_rent_backend/       # Node.js / Express backend
│   ├── src/
│   ├── migrations/
│   ├── seeders/
│   ├── tests/
│   ├── docs/
│   ├── postman/
│   ├── .env.example
│   └── README.md
└── README.md
```

## Getting Started

### Prerequisites

- Git
- Flutter SDK with Dart compatible with the project's SDK constraint (`^3.14.0`)
- Node.js 22 or later and npm
- A running PostgreSQL server
- Chrome, an Android emulator or an Android device
- Firebase configuration for the chosen frontend platform

### 1. Clone the repository

```bash
git clone https://github.com/arisha-30/BuildRent-App.git
cd BuildRent-App
```

### 2. Configure and run the backend

```bash
cd build_rent_backend
npm ci
```

Copy `.env.example` to `.env` and configure the database credentials, token secret and allowed web origins. The current development configuration uses PostgreSQL on port `5432`, database `build_rent_dev`, schema `buildrent` and API port `3000`.

For a fresh development database, run:

```bash
npm run db:create
npm run migrate
npm run seed
npm start
```

Database creation requires appropriate PostgreSQL permissions. Seed data is optional; for an existing migrated database, run `npm start`.

The current setup uses an existing PostgreSQL server, not the retired local cluster helper. See the [backend README](build_rent_backend/README.md) for database configuration and test setup.

### 3. Configure and run the frontend

Open a second terminal from the repository root:

```bash
cd build_rent_proj
flutter pub get
```

Update `serverUrl` in [api_constants.dart](build_rent_proj/lib/constants/api_constants.dart) to point to your running backend. The app automatically appends `/api/v1` to the server URL.

For local web development, use `http://localhost:3000`, add `http://localhost:8080` to the backend's `CORS_ORIGINS` and restart the backend.

```bash
flutter run -d chrome --web-port=8080
```

For Android, run `flutter run` with a connected emulator or device. Use an API address reachable from that device; the standard Android emulator can use `http://10.0.2.2:3000`. Android may require development-only cleartext HTTP configuration.

For remote testing, configure an active ngrok or deployed HTTPS URL. The committed ngrok URL is not assumed to be permanently available.

See the [frontend README](build_rent_proj/README.md) for detailed setup and configuration.

## API Modules

| Module | Functionality |
| --- | --- |
| Authentication | Registration, login, refresh, logout and current account |
| Equipment | Equipment catalog and listing details |
| Customer bookings | Create, view and cancel rental bookings |
| Vendor dashboard | Inventory and booking statistics |
| Vendor equipment | Create, edit and manage equipment listings |
| Vendor bookings | Request approval, rejection and rental status updates |
| Availability | Manage blocked rental dates |

The API uses the `/api/v1` prefix. Protected endpoints require a bearer access token. Server and database status can be checked at `/health` and `/ready`, respectively.

## Rental Workflow

```mermaid
flowchart LR
    P[Pending] -->|Approve| C[Confirmed]
    P -->|Reject| R[Rejected]
    P -->|Cancel| X[Cancelled]
    C -->|Cancel| X
    C -->|Handover| A[Active]
    A -->|Return| D[Completed]
```

Pending requests do not reserve dates until approval. The backend validates availability, rejects overlapping confirmed or active rentals, and calculates the final booking amount using the inclusive rental duration.

**Total rental amount = Daily rate × Number of rental days (inclusive)**

## Testing

- Backend: `npm test` from the backend directory after configuring the isolated test database.
- Frontend: `flutter analyze` and `flutter build web` from the frontend directory.
- API: Import the provided [Postman collection](build_rent_backend/postman/collections.json) and follow the backend instructions before running it against development data.

## Documentation

| Documentation | Description |
| --- | --- |
| [Frontend README](build_rent_proj/README.md) | Flutter architecture, GetX controllers, API integration and frontend setup |
| [Backend README](build_rent_backend/README.md) | Backend architecture, database configuration, API behavior and tests |
| [API Integration Guide](build_rent_backend/Integration%20guide.md) | API integration details |
| [Backend Docs](build_rent_backend/docs/) | Additional API and verification documentation |

## Current Scope

The main customer and vendor workflows have REST API integration implemented in the source code. The app requires a running and reachable backend. Password recovery is currently a demo OTP flow; real password-reset email or SMS, online payments, reviews, messaging and notifications are not part of the current backend scope.

Keep database credentials, token secrets and `.env` files out of version control.
