# ParkSpot Security Review & Prototype Limitations

This document summarizes the security posture of the Flutter application inside `Source-Code/`.

## 1. Permissions (Least Privilege)
- **Android (`android/app/src/main/AndroidManifest.xml`):** Only `android.permission.INTERNET` is requested, solely to fetch OpenStreetMap tiles in `flutter_map`.
- No location, camera, microphone, contacts, SMS, phone, or external storage permissions are requested.

## 2. Credentials & Secrets
- No API keys, OAuth secrets, paid map keys, or backend credentials are hardcoded in the source code.
- OpenStreetMap tiles are free and require only the standard `userAgentPackageName` header.
- **No spyware, keyloggers, or hidden monitoring** exist anywhere in the Flutter application (`Source-Code/`).

> **Repository Note:** The outer template directory contains pre-existing files under `setup/keylogger/` that predate our Flutter app changes. They are **not** referenced by, bundled into, or executed by the Flutter app. Remove `setup/keylogger/` before distributing the repository if it is not required.

## 3. Local Storage
- All offline state (`locations`, `slotsByLocation`, `bookings`) is stored locally via `shared_preferences` (`LocalStorageService`, `LocalParkingStateRepository`, `LocalBookingRepository`).
- **Prototype limitation:** `shared_preferences` stores plaintext JSON inside app-private storage. It does **not** store passwords, payment details, or authentication tokens. If sensitive personal data is added in the future, migrate to encrypted storage (e.g., `flutter_secure_storage` or SQLite with SQLCipher).

## 4. Input Validation & Backup Safety
- **Booking inputs (`ParkingBookingController.validateDetails`):** Validates driver name length, alphanumeric vehicle plate format, duration bounds (`1–12` hours), non-past start time, and prevents duplicate/overlapping active bookings by slot or vehicle.
- **Admin location inputs (`validateLocationInput`):** Validates name/area/address length, latitude (`-90` to `90`), longitude (`-180` to `180`), positive capacity, `0 <= availableSlots <= totalSlots`, and non-negative charges.
- **Slot & pricing inputs:** Blocks duplicate slot numbers, negative hourly charges, and contradictory status changes on slots held by active bookings.
- **Backup restore (`LocalParkingStateRepository.decodeBackup`):** Validates JSON syntax, root object type, `schemaVersion`, required sections, coordinate ranges, slot bounds, and non-negative rates before replacing live state.

## 5. Destructive Action Guards
- **Cancel booking:** Requires explicit confirmation via `showCancelBookingDialog`; marks the booking `Cancelled`, preserves the record in history, and releases the slot back to `Available`.
- **Delete parking location:** Requires explicit confirmation dialog reporting how many bookings reference the facility, and preserves all historical booking records.

## 6. Release & Prototype Limitations
- **Android signing:** `android/app/build.gradle.kts` currently signs release builds with the Flutter debug key. Configure a dedicated production keystore before Play Store distribution.
- **Package / App ID:** Currently `com.example.rainwater_calculator`; update to a unique production identifier before publishing.
- **Simulated data:** Availability counts, slot bays, and bookings are local demo data (no live IoT sensors, cloud backend, or user authentication).
- **Backup export:** Exports to clipboard as unencrypted JSON; avoid sharing backup text containing real personal details.
