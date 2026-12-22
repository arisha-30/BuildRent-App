# BuildRent — Flutter Frontend

BuildRent is a construction equipment rental application built with Flutter and GetX. It provides separate interfaces for customers and equipment vendors, connected to the BuildRent REST API for authentication, equipment discovery, rental bookings and inventory management.

## Features

### Customer

- Account registration and login.
- Equipment discovery by city, category and search.
- Equipment details, rental prices, location and availability.
- Favorites within the current app session.
- Date selection and rental booking requests.
- Booking details, status tracking and cancellation of eligible bookings.
- Profile information and booking summaries.

### Vendor

- Role-based vendor dashboard with equipment and booking statistics.
- Equipment listing management, including adding and editing equipment.
- Equipment pricing, condition and availability management.
- Booking request review, approval and rejection.
- Active rental management, handover and return.
- Rental history and availability calendar with date blocking and unblocking.

### Shared Features

- Flutter Material Design with a navy and orange color scheme.
- Light and dark modes, with locally persisted theme preferences.
- Reactive application state and navigation using GetX.
- HTTP-based communication with the Express backend.
- Authentication with access and refresh tokens.
- Loading states, form validation and API error handling.

## Technology Stack

| Technology | Purpose |
|---|---|
| Flutter / Dart | Cross-platform application development |
| GetX | State management, dependency injection and navigation |
| HTTP | REST API communication |
| SharedPreferences | Local theme preference storage |
| Firebase Core | Firebase initialization at application startup |
| Flutter Map, LatLong2, Geolocator | Map and location-related dependencies |
| URL Launcher | Opening external URLs |

The frontend's Dart SDK constraint is `^3.14.0`. See [pubspec.yaml](pubspec.yaml) for all dependencies and version constraints.

## Project Structure

```text
build_rent_proj/
├── android/
├── web/
├── assets/
│   └── images/
├── lib/
│   ├── app/                      # Application theme
│   ├── constants/
│   │   ├── api_constants.dart    # Backend URL and endpoint definitions
│   │   ├── app_colors.dart       # Shared colors
│   │   └── images.dart           # Image asset paths
│   ├── controllers/              # GetX controllers and API operations
│   ├── model/                    # Application models
│   ├── view/                     # Screens and user interfaces
│   ├── widgets/                  # Reusable UI components
│   ├── firebase_options.dart     # Generated Firebase configuration
│   └── main.dart                 # Application entry point
├── pubspec.yaml
└── README.md
```

## Application Architecture

```mermaid
flowchart LR
    V[Flutter Screens] <--> C[GetX Controllers]
    C <--> M[Data Models]
    C <-->|HTTP / JSON| A[Express REST API]
    A <--> D[(PostgreSQL)]
```

The frontend separates screens, controllers, models and reusable widgets. GetX controllers manage reactive UI state and communicate with the backend through the Dart HTTP package. The backend is responsible for authenticating accounts, enforcing ownership rules, validating bookings and persisting shared rental data.

### Main Controllers

| Controller | Responsibility |
|---|---|
| `auth_controller.dart` | Login, registration, account details, logout and token refresh |
| `login_controller.dart` | Login form and user routing |
| `signup_controller.dart` | Registration form and role selection |
| `home_controller.dart` | Fetching equipment, city/category selection, search and favorites |
| `equipment_detail_controller.dart` | Equipment detail screen state |
| `booking_controller.dart` | Rental date selection and booking confirmation |
| `bookings_list_controller.dart` | Fetching, creating, viewing and cancelling customer bookings |
| `admin_controller.dart` | Vendor dashboard, inventory and booking management |
| `equipment_form_controller.dart` | Equipment creation and editing forms |
| `availability_controller.dart` | Rental availability and blocked dates |
| `profile_controller.dart` | Account details and customer booking summaries |
| `theme_controller.dart` | Theme switching and preference persistence |
| `forgot_password_controller.dart` | Demonstration OTP interface |

The legacy name `AdminController` refers to the vendor interface, not a platform administrator.

## Backend API Integration

The API endpoints are centralized in [lib/constants/api_constants.dart](lib/constants/api_constants.dart). The frontend uses this configuration to build versioned URLs under `/api/v1`.

| Feature | API endpoints (relative to /api/v1) |
|---|---|
| Authentication | `POST /auth/login`, `POST /auth/register`, `POST /auth/refresh`, `POST /auth/logout` |
| Profile | `GET /auth/me` |
| Equipment catalog | `GET /equipment` |
| Customer bookings | `GET /customer/bookings`, `POST /customer/bookings` |
| Booking details and cancellation | `GET /customer/bookings/:id`, `POST /customer/bookings/:id/cancel` |
| Vendor dashboard | `GET /vendor/dashboard` |
| Vendor inventory | `GET /vendor/equipment`, `POST /vendor/equipment`, `GET /vendor/equipment/:id`, `PATCH /vendor/equipment/:id` |
| Vendor bookings | `GET /vendor/bookings`, `GET /vendor/bookings/:id`, `PATCH /vendor/bookings/:id/status` |
| Availability | `GET /vendor/equipment/:id/blocks`, `POST /vendor/equipment/:id/blocks`, `DELETE /vendor/equipment/:id/blocks/:blockId` |

### Authentication and Session Handling

- Login and registration send HTTP requests to the backend.
- Account identity and customer/vendor role are obtained from the API response.
- Protected requests include a bearer access token.
- The authentication controller keeps access and refresh tokens in memory and tracks their expiration.
- Token refresh operations are coordinated to avoid concurrent refresh requests.
- Expired or rejected sessions trigger reauthentication when recovery fails.
- Logout attempts to revoke the server session and clears local account state.

Because tokens are held in memory, restarting the app requires signing in again. SharedPreferences is used for theme preferences rather than as the primary storage for accounts, equipment or bookings.

### Firebase

The application initializes Firebase Core in `main.dart` using its generated platform configuration. However, the current authentication and rental workflows use the Node.js REST API and PostgreSQL, not local-only authentication or Firebase Authentication as the primary account service.

## Getting Started

### Prerequisites

- Flutter SDK with a compatible Dart SDK (`^3.14.0`)
- Android Studio / Android SDK or Google Chrome
- A configured Firebase project for the selected platform
- A running BuildRent backend and PostgreSQL database

Run `flutter doctor` to check the development environment.

### 1. Clone the repository

```bash
git clone https://github.com/arisha-30/BuildRent-App.git
cd BuildRent-App/build_rent_proj
```

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Start the backend

Follow the [backend README](../build_rent_backend/README.md) and [main project README](../README.md) for database configuration, migrations and optional seed data.

Once the backend is configured, run the following in the backend directory:

```bash
npm start
```

The default API port is `3000`.

### 4. Configure the API URL

Open `lib/constants/api_constants.dart` and set `serverUrl` to the address of your running backend.

For Flutter Web on the same computer:

```dart
static const String serverUrl = 'http://localhost:3000';
```

The existing `baseUrl` automatically appends `/api/v1`. Do not append this prefix to `serverUrl` yourself.

| Platform | Backend address |
|---|---|
| Chrome on the backend computer | `http://localhost:3000` |
| Standard Android emulator | `http://10.0.2.2:3000` |
| Physical Android device | Reachable LAN address or HTTPS API URL |
| Remote development | Active ngrok tunnel or deployed HTTPS API |

The committed configuration currently contains an ngrok URL. Replace it with your own working backend address if the original tunnel is offline. When using physical devices, configure server binding and network access appropriately. Android may require development-only cleartext HTTP configuration; prefer HTTPS when using an external API.

For Chrome, add the exact frontend origin (for example, `http://localhost:8080`) to the backend's `CORS_ORIGINS` environment setting and restart the backend.

### 5. Run the app

For web:

```bash
flutter run -d chrome --web-port=8080
```

For Android, connect a device or start an emulator:

```bash
flutter devices
flutter run
```

If the app fails to load data, verify the backend's `/health` and `/ready` endpoints, API URL, network connectivity and browser CORS configuration.

## Booking Lifecycle

```mermaid
flowchart LR
    P[Pending] -->|Vendor approves| C[Confirmed]
    P -->|Vendor rejects| R[Rejected]
    P -->|Customer cancels| X[Cancelled]
    C -->|Customer cancels| X
    C -->|Handover| A[Active]
    A -->|Return| D[Completed]
```

The frontend lets the customer select rental dates and displays an estimated amount based on the daily rate and inclusive rental duration. The backend validates availability and calculates the authoritative booking total.

### Try the application

1. Register a vendor account, or sign in using a seeded development vendor account.
2. Add an equipment listing with its location and daily rental price.
3. Sign in as a customer, find the equipment and request a rental.
4. Return to the vendor account and approve or reject the request.
5. For an approved booking, start the rental and mark it completed when returned.
6. Sign in again as the customer to check the updated booking status.
7. Use the vendor availability calendar to block and unblock dates.

Seeded demo account details are available in the [backend documentation](../build_rent_backend/README.md). They require a seeded, reachable backend database.

## Build and Verify

Run static analysis:

```bash
flutter analyze
```

Build for web:

```bash
flutter build web
```

Build an Android APK:

```bash
flutter build apk
```

Successful builds depend on compatible Flutter/Dart tooling and valid platform configuration. The backend includes API tests and a Postman collection for independent verification.

## Current Limitations

- The forgot-password/OTP screen is a demonstration only; it does not send real OTP messages or reset account passwords.
- Favorites are maintained in app state and are not synchronized through the backend.
- Authentication sessions are not persisted across app restarts.
- The frontend requires a running, reachable backend for its API-driven functionality.
- Online payments, reviews, messaging and notifications are outside the current backend scope.

## Related Documentation

- [Main project README](../README.md)
- [Backend README](../build_rent_backend/README.md)
- [API integration guide](../build_rent_backend/Integration%20guide.md)
- [Postman collection](../build_rent_backend/postman/collections.json)
