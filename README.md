# yeneSuq

Offline-first store management for small shops. Track stock, record sales, follow up on customer credit, log expenses and see how the business is doing — all on the phone, no account or internet required.

<img src="app%20screen.png" alt="yeneSuq app screenshot" width="320">

## Features

- **Products & stock** — add products with units (kg, litre, cm…) and categories, see low-stock status at a glance.
- **Sales** — record cash or credit sales with multiple line items.
- **Credit** — see who owes what, record partial payments, add manual credit entries.
- **Expenses** — log shop expenses by period.
- **Dashboard & reports** — revenue, profit and trends with charts and period filters.
- **Backup** — optional scheduled email backup of your data as CSV (Gmail API).
- **English & Amharic**, light and dark mode.

All data lives in a local SQLite database on the device.

## Download

Grab the latest APK from the [**Releases page**](../../releases/latest), open it on your Android phone and allow "install from unknown sources" when prompted.

> Release APKs are built by GitHub Actions and ship without email-backup credentials, so the backup feature is inactive in them. Build from source with your own `.env` to enable it.

## Build from source

Requirements: [Flutter](https://docs.flutter.dev/get-started/install) 3.41.x stable — newer releases need a Gradle upgrade, Android SDK, JDK 17.

```bash
git clone https://github.com/serdesiyont/yeneSuq.git
cd yeneSuq
cp .env.example .env      # fill in Gmail credentials only if you want email backups
flutter pub get
flutter run               # run on a connected device / emulator
flutter build apk --release
```

The APK lands in `build/app/outputs/flutter-apk/app-release.apk`.

Run the tests with `flutter test`. To launch with a pre-filled demo shop (handy for screenshots), add `--dart-define=DEMO_DATA=true` — this **wipes** the local database on launch.

## Releasing

Push a version tag and CI builds the APK and attaches it to a GitHub release:

```bash
git tag v1.5.0 && git push origin v1.5.0
```
