import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../data/parts.dart';
import '../services/file_prep_service.dart';
import '../services/storage_service.dart';
import '../widgets/audio_controls.dart';

/// Main player screen: PDF viewer (top) + audio controls (bottom).
///
/// Resume logic:
///   - On first build, opens the part stored in [StorageService.lastPartIndex].
///   - Seeks audio to the saved position for that part.
///   - Opens the PDF at the saved page for that part.
///   - Auto-saves audio position every 2 s while playing.
///   - Saves on pause and on app background (via [WidgetsBindingObserver]).
class PlayerScreen extends StatefulWidget {
  final StorageService storage;
  final FilePrepService filePrep;

  const PlayerScreen({
    super.key,
    required this.storage,
    required this.filePrep,
  });

  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen>
    with WidgetsBindingObserver {
  // ── State ────────────────────────────────────────────────────

  late int _currentIndex;
  late final AudioPlayer _audioPlayer;
  late final PdfViewerController _pdfViewerController;

  /// Local path of the PDF currently displayed.
  String? _currentPdfPath;

  /// Page to restore after the PDF document finishes loading.
  int _pendingPage = 1;

  bool _pdfFileReady = false; // true once we've resolved the local path
  String? _pdfError;
  String? _audioError;

  bool _isChangingPart = false;

  Timer? _saveTimer;

  // ── Accessors ────────────────────────────────────────────────

  StorageService get _storage => widget.storage;
  FilePrepService get _filePrep => widget.filePrep;

  // ── Lifecycle ────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _audioPlayer = AudioPlayer();
    _pdfViewerController = PdfViewerController();
    _currentIndex = _storage.lastPartIndex.clamp(0, kTotalParts - 1);
    _loadPart(_currentIndex, isInitial: true);
    _startAutoSave();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _persistProgress();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveTimer?.cancel();
    // Best-effort synchronous save.
    _storage.saveAudioPosition(
        _currentIndex, _audioPlayer.position.inMilliseconds);
    try {
      _storage.savePdfPage(
          _currentIndex, _pdfViewerController.pageNumber.clamp(1, 9999));
    } catch (_) {}
    _audioPlayer.dispose();
    _pdfViewerController.dispose();
    super.dispose();
  }

  // ── Auto-save ────────────────────────────────────────────────

  void _startAutoSave() {
    _saveTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (_audioPlayer.playing) _persistProgress();
    });
  }

  Future<void> _persistProgress() async {
    await _storage.saveAudioPosition(
        _currentIndex, _audioPlayer.position.inMilliseconds);
    try {
      await _storage.savePdfPage(
          _currentIndex, _pdfViewerController.pageNumber.clamp(1, 9999));
    } catch (_) {}
  }

  // ── Part loading ─────────────────────────────────────────────

  Future<void> _loadPart(int index, {bool isInitial = false}) async {
    if (_isChangingPart) return;
    _isChangingPart = true;

    if (!isInitial) await _persistProgress();

    await _audioPlayer.stop();

    setState(() {
      _currentIndex = index;
      _pdfFileReady = false;
      _pdfError = null;
      _audioError = null;
      _currentPdfPath = null;
    });

    await _storage.savePartIndex(index);

    // Load PDF and audio concurrently.
    await Future.wait([
      _loadPdf(index),
      _loadAudio(index),
    ]);

    _isChangingPart = false;
  }

  Future<void> _loadPdf(int index) async {
    final path = _filePrep.getPdfPath(index);
    if (!await File(path).exists()) {
      if (mounted) {
        setState(() {
          _pdfError = 'PDF file not found.\n\nExpected:\n$path\n\n'
              'Make sure assets/data/pdf/ contains all 30 PDF files.';
          _pdfFileReady = true;
        });
      }
      return;
    }

    final savedPage = _storage.getPdfPage(index);
    if (mounted) {
      setState(() {
        _currentPdfPath = path;
        _pendingPage = savedPage;
        _pdfFileReady = true;
      });
    }
  }

  Future<void> _loadAudio(int index) async {
    final path = _filePrep.getAudioPath(index);
    if (!await File(path).exists()) {
      if (mounted) {
        setState(() {
          _audioError = 'Audio file not found.\n\nExpected:\n$path\n\n'
              'Make sure assets/data/mp3/ contains all 30 MP3 files.';
        });
      }
      return;
    }

    try {
      await _audioPlayer.setFilePath(path);
      final savedMs = _storage.getAudioPosition(index);
      if (savedMs > 0) {
        await _audioPlayer.seek(Duration(milliseconds: savedMs));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _audioError = 'Could not load audio: $e');
      }
    }
  }

  // ── Navigation ───────────────────────────────────────────────

  void _previous() {
    if (_currentIndex == 0) {
      _snack('Already at Part 1');
      return;
    }
    _loadPart(_currentIndex - 1);
  }

  void _next() {
    if (_currentIndex == kTotalParts - 1) {
      _snack('You have reached the last part');
      return;
    }
    _loadPart(_currentIndex + 1);
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  // ── Build ────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final partLabel = '${parts[_currentIndex].title} / $kTotalParts';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quran Lessons'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        children: [
          Expanded(child: _buildPdfArea()),
          AudioControls(
            player: _audioPlayer,
            onPrevious: _previous,
            onNext: _next,
            partLabel: partLabel,
          ),
        ],
      ),
    );
  }

  Widget _buildPdfArea() {
    // Still resolving file path
    if (!_pdfFileReady) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Loading PDF…'),
          ],
        ),
      );
    }

    // Error state
    if (_pdfError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.picture_as_pdf_rounded,
                  size: 64, color: Colors.red),
              const SizedBox(height: 16),
              Text(_pdfError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red)),
              if (_audioError != null) ...[
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                const Icon(Icons.audio_file_rounded,
                    size: 48, color: Colors.orange),
                const SizedBox(height: 8),
                Text(_audioError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.orange)),
              ],
            ],
          ),
        ),
      );
    }

    // Render PDF from local file
    return SfPdfViewer.file(
      File(_currentPdfPath!),
      controller: _pdfViewerController,
      // Restore saved page once document has loaded.
      onDocumentLoaded: (_) {
        if (_pendingPage > 1) {
          _pdfViewerController.jumpToPage(_pendingPage);
        }
      },
      // Persist page changes in real time.
      onPageChanged: (details) {
        _storage.savePdfPage(_currentIndex, details.newPageNumber);
      },
    );
  }
}
