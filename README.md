# Expense Tracker (Flutter)

A working Flutter app built from the screens in `../Expense Tracker — Mobile App.html`.

## First-time setup

Only the Dart code is checked in. Generate the platform folders (android/, ios/, …) once:

```bash
cd expense_tracker
flutter create . --project-name expense_tracker --platforms=android,ios
flutter pub get
flutter run
```

`flutter create .` only adds files that are missing. It won't overwrite `lib/` or `test/`.

**Android release builds:** the Inter font is loaded with `google_fonts`, which needs
`<uses-permission android:name="android.permission.INTERNET"/>` in
`android/app/src/main/AndroidManifest.xml`. Debug builds already have it. Without the
permission, the app falls back to the system font.

## Screens

| Design | File | What works |
|---|---|---|
| Home | `screens/home_screen.dart` | Live month total, budget progress, income/kept, top 3 categories, recent expenses, budget alerts (bell) |
| Expenses | `screens/expenses_screen.dart` | Month switcher, category filters, search, grouped by day, tap to edit, swipe to delete with undo |
| Monthly analysis | `screens/analytics_screen.dart` | Donut chart by category, 6-month trend with % change, export month as CSV |
| Add expense / Add income | `screens/add_entry_screen.dart` | Keypad, category/type picker, date picker, note, repeats monthly (income), edit and delete |
| Category detail | `screens/category_detail_screen.dart` | Category total, limit progress, weekly bars, expense list |
| Budget setup | `screens/budget_setup_screen.dart` | Monthly budget, per-category limits, 80% alert toggle |
| Income | `screens/income_screen.dart` | Month income, spent vs kept, 6-month trend, sources list |
| Profile | `screens/profile_screen.dart` | Edit profile, backup toggle and email, currency, CSV export, sign out |
| Delete account | `screens/delete_account_screen.dart` | Type DELETE to confirm, optional CSV copy first, wipes all data |
| *(new)* Welcome | `screens/welcome_screen.dart` | Name and email on first run, optional sample data |

## How it works

- **State:** `lib/app_state.dart` holds a single `ChangeNotifier` (`AppState`), shared through `AppScope` (an `InheritedNotifier`).
- **Storage:** all data is saved as JSON in `shared_preferences` on the device. Amounts are stored as integer cents.
- **Recurring income:** entries marked "Repeats every month" are copied into each new month on app start.
- **Not real yet (no backend):** "Cloud backup" saves a snapshot on the device, and "Export CSV" copies to the clipboard. Replace `AppState.backUpNow()` and `copyToClipboard` when you have a server or want to use `share_plus`.

## Tests

`test/widget_test.dart` covers money formatting, keypad rules, date maths and AppState
(totals, persistence, delete). Run them with `flutter test`.
