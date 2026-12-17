<p align="center">
  <img src="docs/cover.svg" width="100%" alt="Raff — رفّ كتب مجانية على رفّ الليل" />
</p>

<div align="center">

<img src="docs/apple-touch-icon.png" width="112" alt="Raff app icon — books standing on a wooden shelf" />

# Raff — رفّ

### كتب مجانية على رفّ الليل · Free books on a night shelf

Arabic-first, dark-only Flutter reader for discovering free books, building a personal shelf, and reading public-domain classics in full — with no ads, no in-app purchases, and no invented ratings.

[![Version](https://img.shields.io/badge/version-2.10.2-EF8262?style=flat-square&labelColor=100B20)](https://github.com/HusseinMohamed99/Raff/releases/tag/v2.10.2)
[![Flutter](https://img.shields.io/badge/Flutter-3.47.7-EF8262?style=flat-square&labelColor=100B20)](https://flutter.dev)
[![Platform](https://img.shields.io/badge/Android-7.0%2B-EF8262?style=flat-square&labelColor=100B20)](#download)
[![Languages](https://img.shields.io/badge/languages-Arabic%20%7C%20English-EF8262?style=flat-square&labelColor=100B20)](#features)

**[Landing page](https://husseinmohamed99.github.io/Raff/) · [Download signed APK v2.10.2](https://github.com/HusseinMohamed99/Raff/releases/download/v2.10.2/raff-v2.10.2.apk) · [Privacy policy](https://husseinmohamed99.github.io/privacy/raff/)**

> Huawei AppGallery submission is currently in review, so there is no store link yet. The signed APK above is the current public download.

</div>

---

## Screenshots

Real screenshots from the signed v2.10.2 build, Arabic interface:

<p align="center">
  <img src="docs/screenshots/01-home.png" width="19%" alt="Raff home — Arabic shelves on the Night Shelf" />
  <img src="docs/screenshots/02-search.png" width="19%" alt="Raff search with filters" />
  <img src="docs/screenshots/03-details.png" width="19%" alt="Raff book details with source badge" />
  <img src="docs/screenshots/04-my-shelf.png" width="19%" alt="My Shelf — personal library" />
  <img src="docs/screenshots/05-settings.png" width="19%" alt="Raff settings, dark-only Night Shelf" />
</p>

<p align="center"><sub>Home · Search · Book details · My Shelf · Settings — an English interface is one tap away in the app.</sub></p>

## What Raff is

Raff (رفّ, "shelf") presents books the way they deserve to be seen: standing on wooden shelves under a navy night sky (`#100B20`) with coral (`#EF8262`) accents — the **Night Shelf** identity, dark-only by design. It is Arabic-first with full RTL and a one-tap English toggle, built for readers who want free books without fake "FREE" labels, invented ratings, or clutter.

Every fact on screen comes from a real source or is omitted. Each book carries a badge naming where it came from.

## Features

### Discover
- Curated Arabic shelves first (Arabic literature, novels, history, biography, poetry, children's books, heritage, self-development), plus general categories
- Debounced search with recent searches, pagination, and advanced filters (title/author/ISBN qualifiers, language, sort, year window) behind one compact filter sheet
- Book of the day, shelf-based suggestions, similar books, and author book lists — all from real catalogue data
- ISBN barcode scanning with manual-entry fallback and checksum validation

### Read
- **Full-text reading** for public-domain classics from Project Gutenberg: paginated Night Shelf reader with progress, adjustable font, and saved position
- Embedded Google Books preview reader when the publisher allows it, with an honest no-preview state and open-in-browser fallback
- Highlights and notes per book, exportable; reading progress and continue-reading
- Listen-aloud for book descriptions with Arabic/English voice detection

### Your shelf
- Personal library with reading status (on my shelf / reading now / finished), custom named shelves, notes, and your own rating
- Yearly reading goal, reading streak, monthly/yearly challenges, badges earned from real data, and a shareable year-in-books card
- Real reader reviews: signed-in users review once per book, averages are computed from actual reviews only, with reporting
- Goodreads CSV import, JSON backup export/import
- Offline downloads only when a legitimately free file is offered (public-domain text or free EPUB/PDF) — never DRM/ACS links
- Home-screen widget, daily reading reminder, and a daily public-domain quote notification

### Account (optional, guest-first)
- The app is fully usable as a guest. An optional email/password account syncs your shelf, notes, ratings, progress, and goal across devices, with account deletion built in.

## Book sources

| Source | Role |
| --- | --- |
| [Google Books](https://developers.google.com/books) | Wide catalogue, including modern Arabic titles |
| [Project Gutenberg](https://www.gutenberg.org) (via Gutendex, with a bundled classics catalogue as fallback) | Public-domain classics with real full text and download |
| [Open Library](https://openlibrary.org) | Cover and metadata enrichment for books missing artwork |

Results are merged and de-duplicated (ISBN, then title + author), and the source is shown on every book.

## Tech stack

- **Flutter / Dart** — Cubit (`flutter_bloc`) state management, `go_router` navigation, `get_it` dependency injection
- **Networking** — `dio` with typed error handling (`dartz`, `equatable`)
- **Local data** — `shared_preferences`, `path_provider`; offline first-page cache labelled with its real update date
- **Backend (optional, guarded)** — Firebase Auth, Cloud Firestore (owner-only security rules), Remote Config
- **Quality** — `cached_network_image` + `shimmer`, responsive overflow tests at 320/360/390/402 widths, 177 automated tests, lean GitHub Actions CI (format, analyze, test, build)
- **Extras** — `mobile_scanner`, `flutter_tts`, `home_widget`, `flutter_local_notifications`, `share_plus`, `file_picker`, `webview_flutter`

Secrets are never committed: the Google Books API key and any service credentials are passed only via `--dart-define` or CI secrets.

## Download

| | |
| --- | --- |
| Latest release | **v2.10.2** (14 December 2026), signed Android APK, 88.3 MB |
| Requirements | Android 7.0 or later |
| Price | Free — no ads, no in-app purchases |
| Store status | Huawei AppGallery: in review (no store link yet) |

**[Download Raff v2.10.2](https://github.com/HusseinMohamed99/Raff/releases/download/v2.10.2/raff-v2.10.2.apk)** · **[Landing page](https://husseinmohamed99.github.io/Raff/)**

## Run locally

Prerequisites: Flutter 3.47.7 / Dart 3.13.5 (or compatible) and a Google Books API key.

```bash
git clone https://github.com/HusseinMohamed99/Raff.git
cd Raff
flutter pub get
flutter run --dart-define=GOOGLE_BOOKS_API_KEY=YOUR_KEY
```

Without a key the app still launches, but the home feed shows an honest error state instead of books. Never commit the key.

```bash
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
```

## Privacy

Raff collects only what its features need: an optional account email for sync, your shelf/notes/reviews content, and search terms sent to the book sources above. Camera access is used on-device only for ISBN scanning. Full details: **[Privacy policy](https://husseinmohamed99.github.io/privacy/raff/)**.

## About

Built by [Hussein Mohamed](https://github.com/HusseinMohamed99), Flutter developer in Cairo. Raff is one of his published apps — see his [portfolio](https://HusseinMohamed99.github.io) for the rest.

<sub>Application ID `com.hsmsoftware.raff` · Version `2.10.2+26` · Night Shelf identity: navy `#100B20`, coral `#EF8262`</sub>
