# Expense Tracker (Flutter)

A working Flutter app built from the screens in `../Expense Tracker — Mobile App.html`.

## First-time setup

Only the Dart code is checked in. Generate the platform folders (android/, ios/, …) once:

```bash
cd expense_tracker
flutter create . --project-name expense_tracker --platforms=android,ios
flutter pub get
dart run flutter_launcher_icons
flutter run --dart-define-from-file=.env
```

`flutter create .` only adds files that are missing. It won't overwrite `lib/` or `test/`.

**Android release builds:** the Inter font is loaded with `google_fonts`, which needs
`<uses-permission android:name="android.permission.INTERNET"/>` in
`android/app/src/main/AndroidManifest.xml`. Debug builds already have it. Without the
permission, the app falls back to the system font.

## App icon

`assets/icon/app_icon.svg` is the master: the donut from the Analytics screen, a
white ring with one amber segment, on the primary indigo. It is a full 1024x1024
square with no rounded corners, because iOS and Android mask their own.

The PNGs beside it are rendered from the SVG and are what the generator reads.
Because android/, ios/ and web/ are generated rather than checked in, the icon
has to be written into them again whenever they are recreated:

```bash
dart run flutter_launcher_icons
```

Codemagic runs this after `flutter pub get`, once `prepare_platforms.py` has
made android/ and ios/. Settings live under `flutter_launcher_icons:` in
`pubspec.yaml`.

ios/ has to exist before that step even for an Android-only build: the
generator creates the web icon folder when it's missing but writes the iOS
appiconset straight to disk, so an absent ios/ ends the build with
`PathNotFoundException: ios/Runner/Assets.xcassets/AppIcon.appiconset/...`.

`app_icon_foreground.svg` is the same mark without the background, for Android's
adaptive icon. It fills the canvas: flutter_launcher_icons insets it by 16% for
the safe zone, so scaling it down here as well would leave the mark too small.

### Variants

| File | Used for | Background |
|---|---|---|
| `app_icon.svg` | the icon everywhere by default | indigo |
| `app_icon_foreground.svg` | Android adaptive foreground | transparent |
| `app_icon_monochrome.svg` | Android 13 themed icons | transparent |
| `app_icon_dark.svg` | iOS 18 dark appearance | transparent |
| `app_icon_tinted.svg` | iOS 18 tinted appearance | transparent |
| `app_icon_light.svg` | nothing — see below | white |

Android tints the monochrome drawable from its alpha channel, so the amber
segment would be flattened whatever colour it is: that file is one colour
throughout and the two breaks in the ring carry the shape. iOS keeps
luminosity instead, so the tinted file holds the segment as a darker grey.

iOS supplies its own backdrop behind the dark and tinted icons, which is why
those two are drawn on transparency rather than on a tile. The design's
segment grey is faintly blue and iOS wants true greyscale, so
`desaturate_tinted_to_grayscale_ios` flattens it on the way out rather than
the master being changed.

`app_icon_light.svg` is the light tile from the design and is not wired to
anything. iOS 18 has three slots — any, dark and tinted — and "any" is what
light mode shows, so the only way to use the light tile would be to make the
app's icon white by default instead of indigo. Point `image_path` at it if
that is ever wanted.

One wart: the generator writes `web/favicon.png` at 16x16, which is soft on a
retina tab. If the web build is ever shipped, resize it from `app_icon.png`
afterwards.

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
