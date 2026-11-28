# Stackd

A card-style expense and investment tracker. Manual entry, fully offline, no ads, no login. Built with Flutter.

## Features
- Categories: Food, Travel, Essentials, Bills, Investments, plus your own custom ones
- Bill types (Recharge, Room rent, Electricity...) and investment types (SIP, Stocks, FD, Gold)
- Monthly summary, per-category cards, 6-month spending chart
- Edit entries, swipe left to delete, search, sort, daily totals
- Monthly budgets with progress bars, recurring bills with "due soon" reminders
- Quick-add shortcuts, backup/restore (copy and paste), light/dark theme, PIN lock
- All data stays on the device (shared_preferences)

## Run it
1. Install Flutter (https://docs.flutter.dev/get-started/install) and run `flutter doctor`.
2. In this folder, generate the Android/iOS platform folders (keeps `lib/` and `pubspec.yaml` as they are):
   ```
   flutter create . --org com.yourname --project-name stackd
   flutter pub get
   ```
   Pick your own `--org`. The resulting app id (e.g. `com.yourname.stackd`) cannot change after a Play Store release.
3. Connect a phone with USB debugging (or start an emulator) and run `flutter run`.

If `flutter create` adds a `test/widget_test.dart` that fails, keep the one in this repo.

## Share a test build
```
flutter build apk --release
```
The file is `build/app/outputs/flutter-apk/app-release.apk`. Send it to testers; they must allow "install from unknown sources".

## Play Store
```
flutter build appbundle --release
```
Upload `build/app/outputs/bundle/release/app-release.aab`. Before that, create a signing key and follow https://docs.flutter.dev/deployment/android. New personal Play accounts must run a closed test with 12 testers for 14 days before production.

## Project layout
```
lib/main.dart            app entry, theme mode, PIN lock screen
lib/store.dart           all state and persistence (AppStore)
lib/models.dart          Cat, Entry, Quick, Rule
lib/home_page.dart       main screen
lib/entry_sheet.dart     add/edit entry and new-category sheets
lib/settings_pages.dart  settings menu and its sub pages
lib/theme.dart           palette and card widgets
lib/util.dart            date and rupee formatting
test/widget_test.dart    formatting tests
```

## Notes
- The PIN is a convenience lock stored on the device, not strong security.
- Backups made in the web version of Stackd can be pasted into Import.
