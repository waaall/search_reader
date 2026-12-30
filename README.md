# search_reader

[简体中文](README_ZH.md) | English

A local fiction reader. The goal is to import txt / epub novels into the device sandbox and provide a library, reading progress, full-text search, bookmarks, and adjustable reading experience. All books and indexes are stored locally and do not rely on any cloud service.

## Current Features

- Import local txt / epub files and copy them into the app sandbox.
- Automatically detect common Chinese text encodings: UTF-8, UTF-16, GBK / GB18030.
- Parse novels by chapter; if no chapter can be detected, the book remains one logical chapter while invisible bounded render segments are generated internally.
- Resume the last book from the top of the library. Other books are sorted by reading or import time and displayed in two columns on wide screens. Covers are drawn locally from book titles.
- Choose Landscape, Minimal, or Hardcover in Settings → Default cover style. Use a book’s menu → Change cover to override the default for that book or switch back to the library default.
- Import books from the top right of the library and track progress or errors. Long-press a book or open its menu to select multiple books.
- The reader limits line width on wide screens. The footer shows the chapter title and progress within that chapter. The library shows progress through the whole book.
- Reader page supports two reading modes:
  - **Paginated mode**: computes only the current page with `TextPainter`, allowing a page to continue across internal render segments.
    Tap either side or swipe horizontally to turn a page. In-chapter turns use a paper animation by default. Disable it in reading settings or enable reduced motion on your device.
  - **Scroll mode**: lazily builds nearby segments with slivers and saves progress after scrolling stops.
- Reading settings: font size, line spacing, light / dark / sepia themes, and paginated / scroll modes.
- Persist reading progress and restore the last position when reopening a book.
- Bookmarks: add bookmarks from the reader, view them in the contents / bookmarks drawer, and view or delete them from the global bookmarks page.
- Full-text search: SQLite FTS5 + Dart-side bigram index, supporting Chinese keywords with 2 or more characters; search results can jump to the matching chapter position.
- App-level theme uses `flex_color_scheme` for consistent Material component radius and interaction effects.
- Library, search, bookmarks, and other pages use lightweight entrance animations; the text scrolling area avoids high-frequency rebuilds.

## Tech Stack

- Flutter 3.x / Dart 3.x
- Riverpod 2.x
- SQLite: `sqflite` + `sqflite_common_ffi`
- FTS5: `unicode61` + Dart bigram tokens
- Files and paths: `file_picker`, `path_provider`, `path`
- Text and book parsing: `enough_convert`, `epubx`, `html`, `archive`
- Themes and animations: `flex_color_scheme`, `flutter_animate`

## Documentation

The project documentation is currently written in Chinese:

- Product requirements: [`docs/demand/01-product-requirements.md`](docs/demand/01-product-requirements.md)
- Technical design: [`docs/dev/02-technical-design.md`](docs/dev/02-technical-design.md)
- Build and release: [`docs/dev/03-build-and-release.md`](docs/dev/03-build-and-release.md)

## Local Development

```bash
flutter pub get
flutter run
```

Common checks:

```bash
flutter analyze
flutter test
```

## Build

Detailed Android / macOS toolchain instructions are available in [`docs/dev/03-build-and-release.md`](docs/dev/03-build-and-release.md). After the environment is configured, common commands are:

```bash
flutter build apk --release --target-platform android-arm64 --split-per-abi
flutter build macos    # macOS .app
```

By default, build only the ARM64 phone APK (`build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`). Build other architectures, a universal APK, or an AAB only when explicitly requested.

> The current Android release build still uses the debug signing key. This is suitable for personal use or small-scale distribution; replace it with a release keystore before publishing to an app store.

## Data & Privacy

- Book files are copied into the `books/` subdirectory under the app documents directory.
- The database file is `search_reader.db`; it stores book metadata, logical chapters, render segments, indexes, reading progress, settings, and bookmarks.
- Full-text indexes and reading data are stored only on the local device.
