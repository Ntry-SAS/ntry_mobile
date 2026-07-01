# Ntry Mobile

The resident-facing Flutter app for **Ntry**, a smart dorm access system that replaces physical keys and RFID cards with a smartphone. Paired with [`ntry_edge`](https://github.com/Ntry-SAS/ntry_edge), the M5Stack-based firmware that drives the physical lock.

## Entry Methods

- **BLE Proximity (Walk-Up Entry)** — the door unlocks automatically when a resident's phone is within ~2 feet, no interaction required
- **Manual App Unlock** — tap "Unlock" in the app to trigger the door remotely
- **Guest QR Code** — generate a time-limited, revocable QR pass for a visitor to scan at the door

## Roles

- **Resident** — unlock their own door, manage guest passes, view access history
- **Admin** — manage locks and locations, force-unlock, view live access logs across the system
- **Guest** — redeem a passkey/QR without needing the app

## Stack

Flutter · Firebase (Auth, Firestore, Cloud Functions) · Google Cloud IoT Core (device identity/MQTT) · BLE proximity advertising

## Project Structure

```
lib/
├── auth/           # Sign-in, session handling
├── Database/        # Firestore data access
├── providers/        # App state
├── routing/          # Navigation
├── screens/
│   ├── admin/         # Lock/location management, live access log
│   ├── resident/       # Unlock, guest pass management
│   └── guest/          # Passkey redemption
├── services/          # BLE, Cloud Functions calls
├── theme/
└── widgets/
```

## Setup

See [`SSOT.md`](./SSOT.md) for the full developer reference — architecture, Firestore schema, hardware wiring, and setup steps for both the Flutter app and the M5Stack firmware. Short version:

```bash
flutter pub get
flutterfire configure   # generates lib/firebase_options.dart for your own Firebase project
flutter run -d <device>
```

BLE background advertising doesn't work on simulators — you'll need a physical iOS or Android device to test proximity unlock.

## Team

Built by Eli Manning, Elliott Willer, Josue Hernandez, and Johnathan Fierro for EGR 302 — Jr. Design Project.
