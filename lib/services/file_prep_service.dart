import 'dart:io';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_provider/path_provider.dart';

import '../data/parts.dart';
import 'storage_service.dart';

/// Copies audio and PDF assets from the app bundle into the device's
/// documents directory on first run, so players can open them by file path.
///
/// Why this is needed:
///   just_audio and pdfx both require a real file path, not an asset key.
///
/// Layout on device after preparation:
///   {documents}/quran_data/mp3/01.mp3 ... 30.mp3
///   {documents}/quran_data/pdf/01.pdf ... 30.pdf
class FilePrepService {
  final StorageService _storage;
  final String _baseDir;

  FilePrepService._(this._storage, this._baseDir);

  /// Create and initialise the service (resolves the base directory).
  static Future<FilePrepService> create(StorageService storage) async {
    final docDir = await getApplicationDocumentsDirectory();
    final baseDir = '${docDir.path}/quran_data';
    return FilePrepService._(storage, baseDir);
  }

  // ── Path helpers ────────────────────────────────────────────

  /// Local file path for the audio of [partIndex] (0-based).
  String getAudioPath(int partIndex) {
    final fileName = parts[partIndex].audioAssetPath.split('/').last;
    return '$_baseDir/mp3/$fileName';
  }

  /// Local file path for the PDF of [partIndex] (0-based).
  String getPdfPath(int partIndex) {
    final fileName = parts[partIndex].pdfAssetPath.split('/').last;
    return '$_baseDir/pdf/$fileName';
  }

  // ── Preparation ─────────────────────────────────────────────

  /// Copy all assets to the documents directory if not already done.
  ///
  /// [onProgress] is called with (copiedSoFar, totalFiles) after each file.
  ///
  /// Skips individual files that already exist (fast on subsequent cold starts).
  /// Re-copies everything if the preparation flag is false (e.g. after reinstall).
  Future<void> prepareFiles({
    void Function(int current, int total)? onProgress,
  }) async {
    if (_storage.filesPrepared) {
      // Quick integrity check: verify at least the first and last files exist.
      final ok = await File(getAudioPath(0)).exists() &&
          await File(getPdfPath(0)).exists() &&
          await File(getAudioPath(kTotalParts - 1)).exists() &&
          await File(getPdfPath(kTotalParts - 1)).exists();
      if (ok) return; // All good, nothing to do.
    }

    // Ensure subdirectories exist.
    await Directory('$_baseDir/mp3').create(recursive: true);
    await Directory('$_baseDir/pdf').create(recursive: true);

    final total = kTotalParts * 2; // one audio + one PDF per part
    int current = 0;

    for (int i = 0; i < kTotalParts; i++) {
      final part = parts[i];

      await _copyAsset(part.audioAssetPath, getAudioPath(i));
      current++;
      onProgress?.call(current, total);

      await _copyAsset(part.pdfAssetPath, getPdfPath(i));
      current++;
      onProgress?.call(current, total);
    }

    await _storage.setFilesPrepared(true);
  }

  /// Copy a single asset to [destPath] if it does not already exist.
  Future<void> _copyAsset(String assetKey, String destPath) async {
    final dest = File(destPath);
    if (await dest.exists()) return; // Already copied on a previous run.

    try {
      final data = await rootBundle.load(assetKey);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      await dest.writeAsBytes(bytes, flush: true);
    } catch (e) {
      // Asset missing from bundle – the UI will show a "file not found" error.
      // Do not rethrow so the rest of preparation continues.
      debugPrint('[FilePrepService] Could not copy "$assetKey": $e');
    }
  }
}
