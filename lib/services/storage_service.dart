import 'package:shared_preferences/shared_preferences.dart';

/// Persists all playback state across app restarts using SharedPreferences.
///
/// Stored keys:
///   last_part_index            – last opened part (0-based)
///   audio_pos_{index}          – saved audio position in milliseconds
///   pdf_page_{index}           – saved PDF page number (1-based)
///   files_prepared             – whether asset-to-file copy has completed
class StorageService {
  static const _keyLastPart = 'last_part_index';
  static const _keyAudioPos = 'audio_pos_';
  static const _keyPdfPage = 'pdf_page_';
  static const _keyFilesPrepared = 'files_prepared';

  final SharedPreferences _prefs;

  StorageService._(this._prefs);

  /// Create and return a ready StorageService.
  static Future<StorageService> create() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService._(prefs);
  }

  // ── Part index ──────────────────────────────────────────────

  /// Last opened part index (0-based). Defaults to 0.
  int get lastPartIndex => _prefs.getInt(_keyLastPart) ?? 0;

  Future<void> savePartIndex(int index) =>
      _prefs.setInt(_keyLastPart, index);

  // ── Audio position ──────────────────────────────────────────

  /// Saved audio position for [partIndex] in milliseconds. Defaults to 0.
  int getAudioPosition(int partIndex) =>
      _prefs.getInt('$_keyAudioPos$partIndex') ?? 0;

  Future<void> saveAudioPosition(int partIndex, int millis) =>
      _prefs.setInt('$_keyAudioPos$partIndex', millis);

  // ── PDF page ────────────────────────────────────────────────

  /// Saved PDF page for [partIndex] (1-based). Defaults to 1.
  int getPdfPage(int partIndex) =>
      (_prefs.getInt('$_keyPdfPage$partIndex') ?? 1).clamp(1, 9999);

  Future<void> savePdfPage(int partIndex, int page) =>
      _prefs.setInt('$_keyPdfPage$partIndex', page);

  // ── File preparation flag ───────────────────────────────────

  /// True once all assets have been copied to the documents directory.
  bool get filesPrepared => _prefs.getBool(_keyFilesPrepared) ?? false;

  Future<void> setFilesPrepared(bool value) =>
      _prefs.setBool(_keyFilesPrepared, value);

  /// Reset the preparation flag so files are re-copied on next launch.
  /// Useful for debugging or after adding new parts.
  Future<void> resetFilesPrepared() => setFilesPrepared(false);
}
