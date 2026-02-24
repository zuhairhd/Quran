// ============================================================
// FILE NAMING CONFIGURATION
// Change these constants to match your actual file names.
// ============================================================

/// Total number of parts in the course.
const int kTotalParts = 30;

/// Asset folder for audio files.
/// Must match the directory declared in pubspec.yaml assets.
const String kAudioAssetFolder = 'assets/data/mp3/';

/// Asset folder for PDF files.
/// Must match the directory declared in pubspec.yaml assets.
const String kPdfAssetFolder = 'assets/data/pdf/';

/// Prefix before the number for audio files.
/// e.g. '' -> '01.mp3', 'audio_' -> 'audio_01.mp3'
const String kAudioPrefix = '';

/// Prefix before the number for PDF files.
/// e.g. '' -> '01.pdf', 'pdf_' -> 'pdf_01.pdf'
const String kPdfPrefix = '';

/// Whether numbers are zero-padded to 2 digits.
/// true  -> 01, 02, ..., 30
/// false ->  1,  2, ..., 30
const bool kUsePaddedNumbers = true;

// ============================================================
// DATA MODEL
// ============================================================

/// Immutable data for a single lesson part.
class PartData {
  final int index; // 0-based (0..29)
  final String title; // "Part 1" ... "Part 30"
  final String audioAssetPath; // full asset key
  final String pdfAssetPath; // full asset key

  const PartData({
    required this.index,
    required this.title,
    required this.audioAssetPath,
    required this.pdfAssetPath,
  });
}

// ============================================================
// INTERNAL HELPERS
// ============================================================

String _numStr(int part1Based) =>
    kUsePaddedNumbers ? part1Based.toString().padLeft(2, '0') : part1Based.toString();

String _audioAsset(int part1Based) =>
    '$kAudioAssetFolder$kAudioPrefix${_numStr(part1Based)}.mp3';

String _pdfAsset(int part1Based) =>
    '$kPdfAssetFolder$kPdfPrefix${_numStr(part1Based)}.pdf';

// ============================================================
// THE PARTS LIST (generated, do not edit manually)
// ============================================================

/// All 30 lesson parts. Index 0 = Part 1, index 29 = Part 30.
final List<PartData> parts = List.generate(
  kTotalParts,
  (i) => PartData(
    index: i,
    title: 'Part ${i + 1}',
    audioAssetPath: _audioAsset(i + 1),
    pdfAssetPath: _pdfAsset(i + 1),
  ),
  growable: false,
);
