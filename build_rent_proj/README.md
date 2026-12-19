# BuildRent

Flutter/GetX equipment rental app with connected customer and owner flows.

## Demo accounts

| Role | Email | Password |
| --- | --- | --- |
| Customer | user@gmail.com | user123 |
| Vendor (original owner login) | admin@gmail.com | admin123 |

The original demo credentials still work. Signup also creates new customer or vendor accounts locally. Emails are case-insensitive and trimmed; duplicate emails (including demo emails) are rejected. New passwords require at least 8 characters. After signup, sign in with the registered credentials; the stored account role determines the destination. Use Logout to switch accounts.

## Features

- Owner dashboard, equipment catalogue, add/edit forms, owner equipment details, booking requests and details, approval/rejection results, rentals, rental history, availability calendar and owner profile.
- Equipment names, categories, descriptions, locations, condition, daily prices, availability and photos from `Images` are editable.
- Added equipment appears in customer home/search/category screens. User requests appear in the vendor dashboard. Approval, rejection, cancellation, handover and return update the shared booking status.
- Inclusive daily pricing; confirmed bookings retain their original equipment details and agreed totals after catalogue edits.
- Overlapping approved rentals and blocked dates are rejected. Pending requests do not reserve dates until approved.
- Navy/orange theme with light and dark modes. Color constants live in `AppColors`; asset paths live in `Images`.
- No earnings, customer reviews, messaging, notifications, settings or admin customer-profile pages.

## Storage and scope

`RentalStore` is a permanent GetX service. It saves equipment, bookings and blocked dates through SharedPreferences and restores them at startup. Both roles share data **on the same installation/browser profile**. Separate devices do not sync; that requires a shared backend and server-side authentication. Initial equipment belongs to the original demo vendor, while bookings start empty. New vendors start with an empty inventory. Customer bookings and vendor equipment/requests are filtered by stable account IDs. Older saved rental records are assigned to the demo accounts during loading.

## Run and verify

```sh
flutter pub get
flutter run
flutter test
flutter analyze --no-fatal-infos
flutter build web
```

The installed Flutter preview SDK reports Material import deprecations. Flutter Material imports are retained because GetX 4 uses those types; the separate material_ui types are incompatible with GetMaterialApp.

## Try the complete flow

1. Log in as vendor, open Equipment, and add equipment with a daily rate.
2. Log out and sign in as customer. Find the equipment, choose dates and confirm a booking.
3. Log in as vendor, open Requests and approve or reject it.
4. For approved requests, open My Rentals, start the rental, then mark it returned/completed.
5. Log in as customer and open My Bookings to see the updated status. Pending and confirmed bookings can be cancelled by the user.
6. Use an equipment detail page's Manage Availability action to block/unblock dates. Restart the app to verify that changes remain saved.

## Account architecture and future backend integration

- `lib/model/account_model.dart`: account ID, name, email, and `AccountRole.customer` / `AccountRole.vendor`. Passwords are not part of the account model.
- `lib/repositories/auth_repository.dart`: asynchronous `signUp`, `signIn`, and `signOut` contract, with `AuthException` for user-facing failures.
- `lib/repositories/local_auth_repository.dart`: current local-only adapter. Saves account records and salted password digests in SharedPreferences; signup accounts survive an app restart on the same installation. This is prototype authentication, not a production security boundary. No real password recovery, email verification, or cross-device authentication is provided.
- `lib/controllers/auth_controller.dart`: current account and role, repository calls, logout, and clearing account-specific UI state.
- Login and signup controllers handle forms, loading/duplicate-submit protection, errors, and routing. The owner screen classes retain their existing internal names; they now serve vendors.

To connect a database/backend, implement `AuthRepository` with your authentication API and replace `LocalAuthRepository()` in `lib/main.dart`. Return an `Account` containing the backend's stable ID and trusted role. Do not query a password table directly from the app: the backend/authentication provider must validate credentials and enforce ownership. Replace the local rental store separately for shared equipment and bookings. Local prototype accounts are not automatically uploaded or migrated to the server.

Accounts persist locally, but signed-in sessions do not: reopening the app requires signing in. The original `admin@gmail.com` email is retained for compatibility and now represents a vendor, not a platform administrator.
