# Stackd 2.0

A card-style expense, income and investment tracker. Manual entry, fully offline, no ads, no login. Built with Flutter 3.22+ (Dart 3.4+).

## What's new in 2.0
- **Data-safe upgrades:** versioned storage, automatic migration, safety copies, read-only safe mode (see `UPGRADING.md`)
- **Fully custom categories:** starter packs (Student, Working professional, Family, Freelancer, Start empty), any emoji, colour, type (Spend / Invest / Income), own sub-types, reorder, hide, delete
- **History tab:** search, filters (category, account, amount, date range), sorting, paged loading, collapsible days
- **Insights tab:** donut by category (tap to drill in), per-category pages (trend, averages, change vs previous period, biggest entries), 6/12-month trend, weekday pattern, top spends, investment split and growth, income and savings rate
- **Income** tracking, **accounts** (Cash, UPI, Bank, your own), **currency** setting
- Faster entry: keypad-first form, repeat last, quick adds, **undo** after delete
- Backups: daily automatic file (last 7), share backup file, CSV export, monthly PDF report, restore from file list or pasted text
- PIN stored as a salted hash, optional fingerprint unlock

Not in this version (they need native Android setup): scheduled bill notifications and a home-screen widget.

## Run it
```
flutter create . --org com.yourname --project-name stackd
flutter pub get
flutter run
```
`flutter create .` adds the android/ios folders and leaves `lib/` and `pubspec.yaml` alone. Keep the repo's `test/widget_test.dart`.

## One-time Android setup (only for fingerprint unlock)
The app works without this; the fingerprint switch will just say it is unavailable.
1. In `android/app/src/main/kotlin/<your/package>/MainActivity.kt`, change the base class to `FlutterFragmentActivity` (import `io.flutter.embedding.android.FlutterFragmentActivity`).
2. In `android/app/src/main/AndroidManifest.xml`, add `<uses-permission android:name="android.permission.USE_BIOMETRIC"/>` above `<application>`.

## Tests
`flutter test` runs the migration and formatting tests. Run it before every release.

## Share a test build
`flutter build apk --release` then send `build/app/outputs/flutter-apk/app-release.apk`.

## Play Store
`flutter build appbundle --release`, then follow https://docs.flutter.dev/deployment/android. Read `UPGRADING.md` first: the app ID and signing key must never change.

## Layout
```
lib/main.dart             app entry, onboarding / lock / safe-mode routing
lib/store.dart            state and persistence (AppStore)
lib/migrations.dart       schema version and upgrade steps
lib/models.dart           Cat, Account, Entry, Quick, Rule, starter packs
lib/shell.dart            bottom tabs (Home, Insights, History)
lib/home_page.dart        month overview and recent entries
lib/transactions_page.dart  history with filters
lib/insights_page.dart    analysis and per-category pages
lib/entry_sheet.dart      keypad-first add/edit sheet
lib/category_pages.dart   category manager and editor
lib/settings_pages.dart   settings and sub pages
lib/onboarding.dart       first-run setup
lib/services.dart         backups, CSV, PDF, fingerprint
lib/charts.dart, widgets.dart, theme.dart, util.dart
```
