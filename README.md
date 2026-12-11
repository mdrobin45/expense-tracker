# Expense Tracker (Flutter)

A working Flutter app built from the screens in `../Expense Tracker — Mobile App.html`.

## First-time setup

Only the Dart code is checked in. Generate the platform folders (android/, ios/, …) once:

```bash
cd expense_tracker
flutter create . --project-name expense_tracker --platforms=android,ios
flutter pub get
flutter run --dart-define-from-file=.env
```

`flutter create .` only adds files that are missing. It won't overwrite `lib/` or `test/`.

**Android release builds:** the Inter font is loaded with `google_fonts`, which needs
`<uses-permission android:name="android.permission.INTERNET"/>` in
`android/app/src/main/AndroidManifest.xml`. Debug builds already have it. Without the
permission, the app falls back to the system font.

## Screens

| Design | File | What works |
|---|---|---|
| Home | `screens/home_screen.dart` | Live month total, budget progress, income/kept, top 3 categories, recent transactions (income and expenses) |
| Expenses | `screens/expenses_screen.dart` | Month switcher, category filters, search, grouped by day, tap to edit, swipe to delete with undo |
| Monthly analysis | `screens/analytics_screen.dart` | Donut chart by category, 6-month trend with % change |
| Add expense / Add income | `screens/add_entry_screen.dart` | Keypad, category/type picker, date picker, note, repeats monthly (income), edit and delete |
| Category detail | `screens/category_detail_screen.dart` | Category total, limit progress, weekly bars, expense list |
| Budget setup | `screens/budget_setup_screen.dart` | Monthly budget, per-category limits, 80% alert toggle |
| Income | `screens/income_screen.dart` | Month income, spent vs kept, 6-month trend, sources list |
| Profile | `screens/profile_screen.dart` | Edit profile, automatic backup to a Google account, currency (incl. BDT), sign out |
| Delete account | `screens/delete_account_screen.dart` | Type DELETE to confirm, optional CSV copy first, wipes all data |
| *(new)* Welcome | `screens/welcome_screen.dart` | Continue with Google (restores a backup), or name and email for device-only use |

## How it works

- **State:** `lib/app_state.dart` holds a single `ChangeNotifier` (`AppState`), shared through `AppScope` (an `InheritedNotifier`).
- **Storage:** all data is saved as JSON in `shared_preferences` on the device, so the app works offline. Amounts are stored as integer cents. The app starts empty (no sample data).
- **Backup (Firebase):** see below.
- **Recurring income:** entries marked "Repeats every month" are copied into each new month on app start.

## Firebase backup

`lib/cloud_backup.dart` talks to Firebase; `lib/firebase_config.dart` reads the project settings from `.env`
(compiled in with `--dart-define-from-file=.env`). While those values are empty the app runs without Firebase
and the Profile screen says backup isn't set up.

- **Authentication:** Google sign-in (`google_sign_in`) then Firebase Auth. From the Profile screen ("Add" / "Change")
  or "Continue with Google" on the welcome screen.
- **Database:** Cloud Firestore. `users/{uid}` holds profile, budget and preferences; `users/{uid}/expenses/{id}` and
  `users/{uid}/incomes/{id}` hold one document per record.
- **File storage:** Cloud Storage. `backups/{uid}/latest.json` is a full JSON copy, refreshed a few seconds after changes.
- **Automatic backup:** when an account is connected and the switch is on, every new record, edit and delete is written
  to Firestore immediately (Firestore queues writes while offline). Turning it on, or connecting an account, makes the
  cloud match the phone. Connecting also restores records from the cloud that aren't on the phone.
- **Security rules:** `firebase/firestore.rules` and `firebase/storage.rules` (each user can only reach their own data).
- **Delete account** also deletes the cloud data.

## Tests

`test/widget_test.dart` covers money formatting, keypad rules, date maths and AppState
(totals, persistence, delete). Run them with `flutter test`.
