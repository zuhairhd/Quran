import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

/// Bottom panel: part label, seek bar with elapsed/remaining time,
/// and Previous / Play-Pause / Next buttons.
class AudioControls extends StatelessWidget {
  final AudioPlayer player;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  /// Label shown above the seek bar, e.g. "Part 3 / 30".
  final String partLabel;

  const AudioControls({
    super.key,
    required this.player,
    required this.onPrevious,
    required this.onNext,
    required this.partLabel,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(40),
            blurRadius: 6,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Part label ─────────────────────────────────────
          Text(
            partLabel,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 2),

          // ── Seek bar ───────────────────────────────────────
          _SeekBar(player: player),

          // ── Transport buttons ──────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton(
                icon: const Icon(Icons.skip_previous_rounded),
                iconSize: 40,
                tooltip: 'Previous Part',
                onPressed: onPrevious,
              ),
              _PlayPauseButton(player: player),
              IconButton(
                icon: const Icon(Icons.skip_next_rounded),
                iconSize: 40,
                tooltip: 'Next Part',
                onPressed: onNext,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ────────────────────────────────────────────────────────────────────────────
// Internal widgets
// ────────────────────────────────────────────────────────────────────────────

class _SeekBar extends StatelessWidget {
  final AudioPlayer player;
  const _SeekBar({required this.player});

  static String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration?>(
      stream: player.durationStream,
      builder: (context, durSnap) {
        final duration = durSnap.data ?? Duration.zero;
        final maxMs = duration.inMilliseconds.toDouble().clamp(1.0, double.infinity);

        return StreamBuilder<Duration>(
          stream: player.positionStream,
          builder: (context, posSnap) {
            final position = posSnap.data ?? Duration.zero;
            final posMs = position.inMilliseconds
                .toDouble()
                .clamp(0.0, maxMs);

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 7),
                  ),
                  child: Slider(
                    min: 0,
                    max: maxMs,
                    value: posMs,
                    onChanged: duration.inMilliseconds > 0
                        ? (val) => player.seek(
                              Duration(milliseconds: val.toInt()),
                            )
                        : null,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _fmt(position),
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(
                        '-${_fmt(duration - position)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  final AudioPlayer player;
  const _PlayPauseButton({required this.player});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<PlayerState>(
      stream: player.playerStateStream,
      builder: (context, snap) {
        final state = snap.data;
        final playing = state?.playing ?? false;
        final proc = state?.processingState ?? ProcessingState.idle;

        if (proc == ProcessingState.loading ||
            proc == ProcessingState.buffering) {
          return const SizedBox(
            width: 56,
            height: 56,
            child: Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
          );
        }

        return IconButton(
          icon: Icon(
            playing
                ? Icons.pause_circle_filled_rounded
                : Icons.play_circle_filled_rounded,
            color: Theme.of(context).colorScheme.primary,
          ),
          iconSize: 60,
          tooltip: playing ? 'Pause' : 'Play',
          onPressed: () {
            if (playing) {
              player.pause();
            } else {
              player.play();
            }
          },
        );
      },
    );
  }
}
