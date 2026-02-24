# Quran Lessons – Flutter App

A Flutter app (Android + iOS) that plays 30 local audio lessons and displays the matching PDF for each part, fully synced.

---

## File placement

Your asset files are already in the correct locations:

```
assets/
  data/
    mp3/
      01.mp3  02.mp3  ...  30.mp3
    pdf/
      01.pdf  02.pdf  ...  30.pdf
```

These are declared in `pubspec.yaml` as:

```yaml
flutter:
  assets:
    - assets/data/mp3/
    - assets/data/pdf/
```

---

## Naming convention

The current config (in `lib/data/parts.dart`) expects:

| Setting | Value | Result |
|---|---|---|
| `kAudioPrefix` | `''` | `01.mp3`, `02.mp3` … |
| `kPdfPrefix` | `''` | `01.pdf`, `02.pdf` … |
| `kUsePaddedNumbers` | `true` | zero-padded 2-digit numbers |

**To use a different naming scheme** (e.g. `audio_01.mp3`, `pdf_01.pdf`), edit `lib/data/parts.dart`:

```dart
const String kAudioPrefix = 'audio_';
const String kPdfPrefix   = 'pdf_';
```

---

## How to run

```bash
flutter pub get
flutter run
```

On first launch the app copies all asset files to the device's documents directory (`quran_data/`). A progress bar is shown. Subsequent launches use the cached files and start instantly.

---

## Resume logic

| What is saved | When it is saved |
|---|---|
| Last opened part index | On every part change |
| Audio position (ms) per part | Every 2 s while playing, on pause, on background |
| PDF page per part | On every PDF page change + on background |

On next launch the app:
1. Opens the last opened part automatically.
2. Seeks the audio to the saved position.
3. Opens the PDF at the saved page.

---

## How to add more parts

1. Add `31.mp3` to `assets/data/mp3/` and `31.pdf` to `assets/data/pdf/`.
2. Change `kTotalParts` in `lib/data/parts.dart` from `30` to `31`.
3. Call `storage.resetFilesPrepared()` once (or delete & reinstall the app) so the new file gets copied.
4. `flutter run`.

---

## Architecture

```
lib/
  main.dart                   – App entry + loading screen
  data/
    parts.dart                – Data model + naming config (single source of truth)
  services/
    storage_service.dart      – SharedPreferences wrapper (resume state)
    file_prep_service.dart    – Copies assets → device documents dir on first run
  screens/
    player_screen.dart        – Main screen (PDF viewer + audio controls)
  widgets/
    audio_controls.dart       – Seek bar, play/pause, prev/next buttons
```

### Packages used

| Package | Purpose |
|---|---|
| `just_audio` | Audio playback with seek support |
| `pdfx` | PDF rendering from local file path |
| `shared_preferences` | Lightweight key-value persistence |
| `path_provider` | Device documents/cache directory |
