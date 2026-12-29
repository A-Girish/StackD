# Shipping updates without losing user data

## How it works
- All user data is one JSON document under the key `stackd_v1` with a `schema` number (`kSchema` in `lib/migrations.dart`). Data with no `schema` is version 1 (the original app).
- On launch the app compares the saved schema with `kSchema`:
  - **Older:** it first copies the raw data to `stackd_pre_v<old>`, runs the migration steps one by one, then saves the result. Nothing is deleted; new fields get defaults.
  - **Same:** loads normally.
  - **Newer** (user downgraded) or **unreadable:** the app opens in **safe mode**. Saving is disabled so the stored data can never be overwritten, and the user sees a message.
- Restoring a backup also migrates it first and keeps `stackd_pre_import` as a safety copy.
- A daily backup file (last 7) is saved in the app's documents folder.

## Adding a new version of the data format
1. Bump `kSchema` (e.g. 2 -> 3) in `lib/migrations.dart`.
2. Add a step: `final _steps = {1: _v1to2, 2: _v2to3};` and write `_v2to3` to return a copy of the map with new fields added. Never remove user fields.
3. Update `toJson` / `_load` in `lib/store.dart` to read and write the new fields.
4. Add a test in `test/widget_test.dart` that feeds a real v2 JSON sample to `migrate` and checks nothing was lost.
5. Run `flutter test`.

## Release rules (Play Store)
- Keep the **same application ID** forever. A different ID installs as a separate app with empty data.
- Always sign with the **same upload key / Play App Signing key**. Back up the keystore and its password.
- Increase the build number each release (`version: 2.0.1+3` in `pubspec.yaml`; the number after `+` must always go up).
- Updates installed over the old app keep its data automatically.

## Manual upgrade test (do this before every release)
1. Install the **previous** release on a phone and add entries, a custom category, a budget, a PIN.
2. Install the new build over it (do not uninstall).
3. Check every entry, category, budget and the PIN still work.
4. Open Settings > Backup and confirm an automatic backup exists.

## Later: SQLite
When users have many thousands of entries, move storage from one JSON blob to SQLite. Use the same pattern: add a schema step that reads the old blob, writes the rows, and keeps the blob as a safety copy until the migration succeeds.

## Notes on 2.1 data additions
Goals (`goals`), transfers (`to` on entries, category id `_transfer`) and the category `pinned` flag are optional fields that default safely when missing, so they did not need a new schema version. Old data loads unchanged. Transfers are excluded from spending, income and investment totals everywhere.

## Notes on 2.1 data additions
Goals (`goals`), transfers (`to` on entries, category id `_transfer`) and the category `pinned` flag are optional fields that default safely when missing, so they did not need a new schema version. Old data loads unchanged. Transfers are excluded from spending, income and investment totals everywhere.
