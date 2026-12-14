# Raff — رفّ | كتب مجانية

Raff (رفّ, "shelf") is a Flutter free-ebooks browser built on the [Google Books API](https://developers.google.com/books/docs/v1/using) (requires a Google Books API key via `--dart-define`). Application ID: `com.hsmsoftware.raff`. Version `2.9.0+23` (signed download still v2.8.3). Download the [signed Android APK v2.8.3](https://github.com/HusseinMohamed99/Raff/releases/download/v2.8.3/raff-v2.8.3.apk).


## Features (2.5.0)

- Optional account + cloud sync (guest-first): Firebase Auth email/password in Settings; library/shelves/notes/ratings/progress/goal sync to Firestore `users/{uid}` with last-write-wins merge, offline persistence, owner-only `firestore.rules`, account deletion. Firebase console is configured (Email/Password auth, Firestore, owner-only rules) and Android uses the committed `google-services.json` with the google-services Gradle plugin, so sync is ready in Android builds; setup notes in `FIREBASE_SYNC.md`.
- Offline downloads only when Google Books legitimately offers a free epub/pdf (`accessInfo` public-domain/free + direct https `downloadLink`); stored in app documents via `path_provider`, listed with storage used, opened via system viewer, deletable. ACS/DRM links are never treated as downloads.
- ISBN scan (`mobile_scanner`, camera permission) with manual-entry fallback, ISBN-10/13 checksum validation, exact `isbn:` lookup opening book details.
- Packages added in 2.5.0 (owner-approved by name): `firebase_auth`, `cloud_firestore`, `mobile_scanner`, `path_provider`.

## Features (2.4.0)

- Pagination with explicit load-more for search and categories (quota-friendly, no prefetch), advanced search (title/author/ISBN qualifiers, language, sort, year window), and an offline first-page cache labelled with its real last-updated date; explicit 429 quota state.
- Continue reading + per-book progress, yearly reading goal, reading streak, custom named shelves, per-book notes and personal rating, clipboard JSON backup export/import.
- Book of the day (deterministic pick from real featured books), shelf-based suggestions, author-tap book lists, branded share card shared as a PNG image via share_plus, plus copy/WhatsApp/email text sharing.
- Embedded reader (webview_flutter) showing the Google Books preview inside the app when the publisher allows it, with adjustable font, progress, honest no-preview state, and open-in-browser fallback.
- Settings (dark-only Night Shelf): reader font size, results language, clear cache, daily local reading reminder (flutter_local_notifications, inexact scheduling, owner-chosen time).
- Arabic RTL default + English toggle throughout. No invented data or ratings; personal rating is the owner's own.

## Current Features

"Night Shelf" (رفّ الليل): books standing on wooden shelves, dark navy
`#100B20` + coral `#EF8262`, Arabic-first with a one-tap English toggle
(RTL/LTR follows the locale). Bottom navigation: الرئيسية / بحث / رفّي
(Home / Search / My Shelf). No fake ratings or prices — every label shown
comes from the real API response or is omitted.

- **Splash**: Night Shelf identity (logo mark, Raff — رفّ, bilingual tagline), then home.
- **Home**: Greeting header, search entry, and category chips (programming, fiction, science, history, biography, business, cooking, travel). A category is fetched only when its chip is tapped and is cached in memory for the session (shared daily API quota). Featured books stand on a wooden shelf (one leaning); newest arrivals list below. Pull-to-refresh refetches the current category only. Loading shimmer, honest error state with retry (including the HTTP 429 quota message), and empty states.
- **Search**: Real debounced (600 ms, min 2 characters) Google Books search with recent searches persisted locally (max 8, clearable) and an honest empty state.
- **Book Details**: Cached cover with shimmer + shelf-motif fallback, real metadata chips only when present (pages, publisher, published date, language, categories), expandable description, preview button only when `previewLink` exists (`url_launcher`), heart toggle, reading-status selector, and similar books queried by the book's real first category (excluding itself).
- **رفّي (My Shelf)**: Favorites persisted locally with `shared_preferences` (minimal book JSON, renders offline), status per book (على رفّي / بقراه دلوقتي / خلّصته), real counters, status filter, and removal.

Not yet verified live: per-category result counts still need a run with the
owner's API key. Alexandria/Amiri font files are deferred binary assets —
the platform default family is used until they are added.

## Tech Stack

- **Framework**: Flutter & Dart (`>=3.13.5 <4.0.0`)
- **State Management**: `flutter_bloc` (`Cubit`)
- **Navigation**: `go_router`
- **Networking & Error Handling**: `dio`, `dartz`, `equatable`
- **Dependency Injection**: `get_it`
- **Local Storage**: `shared_preferences`
- **UI & Utilities**: `cached_network_image`, `flutter_svg`, `shimmer`, `url_launcher`, `webview_flutter`, `share_plus`, `flutter_local_notifications`, `flutter_localizations` (SDK)
- **Infra (guarded, dart-define only)**: `firebase_core`, `firebase_remote_config`, `sentry_flutter`

## Getting Started

### Prerequisites

- Flutter SDK (`3.47.7` / Dart `3.13.5` or compatible)
- An iOS simulator, Android emulator, or physical device
- A Google Books API key

### Run Locally

```bash
git clone https://github.com/HusseinMohamed99/Raff.git
cd Raff
flutter pub get
flutter run --dart-define=GOOGLE_BOOKS_API_KEY=<your_api_key>
```

The API key is only ever passed via `--dart-define`; never commit it to the
repository. Without a key the app still launches, but the home feed shows an
error state instead of books.

### App Icons

Launcher icons for Android, iOS, macOS and web are generated from the
bookshelf mark by a dependency-free Python script (standard library only):

```bash
python3 tool/generate_icons.py            # writes into the platform folders
python3 tool/generate_icons.py --out-root /tmp/raff-icons   # preview elsewhere
```

Android also ships an adaptive icon (vector foreground on a navy
background) under `android/app/src/main/res/`, so API 26+ devices do not
depend on the generated PNGs.

### Verification Commands

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

## Infrastructure (Firebase / Sentry / Fastlane / CI)

Everything in this section is **guarded**: with no configuration the app
runs fully offline-first — Firebase/Remote Config and Sentry stay disabled
and nothing blocks the user. Configuration is passed **only** via
`--dart-define`; no secret, `google-services.json`, or
`GoogleService-Info.plist` is ever committed.

### Dart-defines (names only)

| Define | Purpose |
| --- | --- |
| `GOOGLE_BOOKS_API_KEY` | Google Books API key (feed/search) |
| `SENTRY_DSN` | Enables Sentry crash reporting (no PII, low sample rate) |
| `APP_ENV` | Sentry environment (default `production`) |
| `FIREBASE_API_KEY` | Firebase options (with the three below) |
| `FIREBASE_APP_ID` | Firebase app id — **pending**: register the Android/iOS apps for `com.hsmsoftware.raff` in the Firebase project first |
| `FIREBASE_MESSAGING_SENDER_ID` | Firebase sender id |
| `FIREBASE_PROJECT_ID` | Firebase project id (default `raff-cc603`; not a secret) |
| `FIREBASE_STORAGE_BUCKET` | Optional; only needed for Firebase Storage |

Remote Config parameters (all optional, safe in-app defaults):
`latest_version`, `min_supported_version`, `force_update_enabled`,
`maintenance_mode`, `maintenance_message_ar`, `maintenance_message_en`.
Maintenance mode shows a bilingual blocking screen; a forced update
blocks only when `force_update_enabled` is true **and** the running
version is below `min_supported_version`.

### Fastlane

```bash
cd android && bundle install && bundle exec fastlane build   # release APK
cd android && bundle exec fastlane beta    # + Firebase App Distribution
cd android && bundle exec fastlane release # APK + App Bundle, no upload
cd ios && bundle install && bundle exec fastlane build       # unsigned iOS
```

Lanes read the defines above from the environment. `beta` skips cleanly
unless `FIREBASE_APP_ID` + `FIREBASE_TOKEN` are set; iOS `beta`/`release`
are placeholders until an Apple Developer account exists. The Android
release build is **debug-signed** until the owner adds a real signing
config — do not publish it to Google Play as-is.

### CI / Release workflows

Canonical copies live in `tool/ci-workflows/` (`ci.yml`, `release.yml`)
so they are part of repo history; the live copies belong in
`.github/workflows/`. The GitHub connector cannot write workflow files,
so **the owner uploads/updates `.github/workflows/*.yml` via the GitHub
web UI** (copy the contents from `tool/ci-workflows/`).

- `ci.yml` — Linux, concurrency-cancelled, docs-only changes ignored:
  format/analyze/test, then a debug APK build (icons generated, no
  dart-defines) uploaded as an artifact.
- `release.yml` — on `v*` tags or manual dispatch: release APK built
  with dart-defines from repository secrets (same names as above;
  absent secrets are omitted), uploaded as an artifact and published
  to a GitHub Release via the `gh` CLI.

### Pending owner setup

1. Register the Android (and later iOS) app `com.hsmsoftware.raff` in
   Firebase, then supply `FIREBASE_API_KEY` / `FIREBASE_APP_ID` /
   `FIREBASE_MESSAGING_SENDER_ID` as defines/secrets.
2. Create the Sentry project and supply `SENTRY_DSN`.
3. Upload the workflow files to `.github/workflows/` via the web UI and
   add the repository secrets.
4. Add a real Android signing config before any store submission.

## Release prep (Stage 5, local — not yet published)

Version stays `2.2.0+4`. Nothing here is committed/pushed by the prep
itself; the owner reviews, commits, and publishes.

### Android toolchain

Migrated from Groovy to the Kotlin-DSL plugins style of the current
Flutter template (`settings.gradle.kts`, `build.gradle.kts`,
`app/build.gradle.kts`):

| Component | Before | After |
| --- | --- | --- |
| Android Gradle Plugin | 7.3.0 (buildscript classpath) | 8.11.1 (plugins DSL) |
| Kotlin | 1.7.10 | 2.2.20 |
| Gradle wrapper | 8.3 | 8.14 |
| Java / Kotlin JVM target | 1.8 | 17 |
| compileSdk / minSdk / targetSdk | `flutter.*Version` (old names) | `flutter.compileSdkVersion` / `flutter.minSdkVersion` / `flutter.targetSdkVersion` (Flutter defaults; minSdk 24 = Android 7.0 on the prep SDK) |
| Jetifier | `android.enableJetifier=true` | removed (obsolete) |

`applicationId`/`namespace` remain `com.hsmsoftware.raff`. The release
build is still **debug-signed** (honest TODO in `app/build.gradle.kts`)
until the owner adds a real signing config.

Note: the prep machine's Flutter 3.50.2 template defaults to AGP 9.3.1 /
Kotlin 2.4.20 / Gradle 9.5.0; the versions above were deliberately kept
in the AGP 8.x / Gradle 8.x line for compatibility with the owner's
Flutter 3.47.7. Revisit when the owner upgrades Flutter.

### APK measure attempt (honest result)

A release APK build was attempted on the prep machine (Temurin JDK
17.0.21.1 + Android SDK platform 36 / build-tools 36.0.0 / NDK
28.2.13676358 installed locally, icons generated, no dart-defines) but
**did not complete in that environment**: the Gradle wrapper download
fails through the machine's proxy (`SSLException: Unsupported or
unrecognized SSL message`), and with Gradle 8.14 seeded manually the
Gradle daemon socket is corrupted there (`Could not receive a message
from the daemon … Unexpected type tag 109`, reproduced on an empty
project). So: **no APK size is claimed**, the app was **not** run on an
emulator or a real device in this stage, and the landing size row stays
«قيد القياس» until a build succeeds. Generated binary icons were
reverted after the attempt.

Owner/Mac next steps: `python3 tool/generate_icons.py`, then
`flutter build apk --release --dart-define=GOOGLE_BOOKS_API_KEY=…`,
install/run on a real device (main screens, no crashes), measure the
APK, fill the landing size/date, capture real screenshots (see
`docs/README-slots.md`), add real signing before any store submission,
and only then publish a GitHub Release and swap “Coming soon” for the
official link.

### Landing page (`docs/`)

`docs/index.html` + circular `docs/favicon.svg` (Arabic-first with an
English section, version 2.3.0, “Coming soon” download, «لا توجد
تقييمات بعد», marked screenshot slots, honest «بكل وضوح» including the
debug-signed disclosure). Publish via GitHub repo → Settings → Pages →
deploy from branch `master`, folder `/docs`. Replace the screenshot
slots and fill size/date first — see `docs/README-slots.md`.


## Privacy & Data Safety

- No account or sign-in. Shelf, shelves, notes, personal ratings, reading
  progress, goal, streak and reader bookmarks are stored **on the device
  only** (shared_preferences) and can be erased in Settings → Erase all
  my data, or exported/imported as a JSON backup the owner copies.
- Books, metadata and previews come from the Google Books API (internet
  required for search/browse; saved shelf and cached pages work offline).
- Sentry crash reporting and Firebase Remote Config run **only** when the
  developer enables them via `--dart-define` keys in a release build;
  without them the app runs fully without either.
- Daily reading reminder is a local notification scheduled on-device.
- No ads, no in-app purchases, no sale of data. Public privacy policy:
  https://husseinmohamed99.github.io/Raff/privacy.html
