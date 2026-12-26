import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../controllers/player_controller.dart';
import '../theme/app_theme.dart';
import 'wavy_progress_painter.dart';

/// Interactive Material 3 Expressive wavy progress bar with zero CPU usage while paused.
class PlayerProgressBar extends StatefulWidget {
  final PlayerController controller;
  final double maxDuration;

  const PlayerProgressBar({
    super.key,
    required this.controller,
    required this.maxDuration,
  });

  @override
  State<PlayerProgressBar> createState() => _PlayerProgressBarState();
}

class _PlayerProgressBarState extends State<PlayerProgressBar> with TickerProviderStateMixin {
  late final AnimationController _phaseController;
  late final AnimationController _amplitudeController;
  bool _isDragging = false;
  double _dragValue = 0.0;

  @override
  void initState() {
    super.initState();
    _phaseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _amplitudeController = AnimationController(
      vsync: this,
      duration: AppMotion.standard,
      value: widget.controller.isPlaying.value ? 1.0 : 0.0,
    );
    widget.controller.isPlaying.addListener(_syncWaveState);
    _syncWaveState();
  }

  @override
  void dispose() {
    widget.controller.isPlaying.removeListener(_syncWaveState);
    _phaseController.dispose();
    _amplitudeController.dispose();
    super.dispose();
  }

  void _syncWaveState() {
    if (!mounted) return;
    final shouldWave = widget.controller.isPlaying.value && !_isDragging;
    if (shouldWave) {
      if (!_phaseController.isAnimating) _phaseController.repeat();
      _amplitudeController.animateTo(1.0, curve: AppMotion.effectsCurve);
    } else {
      _amplitudeController.animateTo(0.0, curve: AppMotion.effectsCurve).whenComplete(() {
        if (mounted && (!widget.controller.isPlaying.value || _isDragging)) {
          _phaseController.stop();
        }
      });
    }
  }

  String _formatTime(double seconds) {
    if (seconds.isNaN || seconds.isInfinite || seconds < 0) return '0:00';
    final d = Duration(seconds: seconds.toInt());
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s < 10 ? '0' : ''}$s';
  }

  double _valueFromLocalX(double localX, double width, double maxDuration) {
    if (width <= 0) return 0.0;
    return (localX / width).clamp(0.0, 1.0) * maxDuration;
  }

  @override
  Widget build(BuildContext context) {
    final maxDuration = widget.maxDuration > 0 ? widget.maxDuration : 1.0;
    final timestampStyle = TextStyle(
      fontSize: 11,
      height: 16 / 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.5,
      color: Colors.white.withValues(alpha: 0.68),
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return ValueListenableBuilder<double>(
      valueListenable: widget.controller.playbackPosition,
      builder: (context, position, _) {
        final currentPos = _isDragging ? _dragValue : position.clamp(0.0, maxDuration);
        final progress = (currentPos / maxDuration).clamp(0.0, 1.0);

        return Row(
          children: [
            Text(_formatTime(currentPos), style: timestampStyle),
            const SizedBox(width: 10),
            Expanded(
              child: RepaintBoundary(
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (d) {
                          final v = _valueFromLocalX(d.localPosition.dx, width, maxDuration);
                          widget.controller.seekTo(Duration(milliseconds: (v * 1000).round()));
                        },
                        onHorizontalDragStart: (d) {
                          setState(() {
                            _isDragging = true;
                            _dragValue = _valueFromLocalX(d.localPosition.dx, width, maxDuration);
                          });
                          _syncWaveState();
                        },
                        onHorizontalDragUpdate: (d) {
                          setState(() {
                            _dragValue = _valueFromLocalX(d.localPosition.dx, width, maxDuration);
                          });
                        },
                        onHorizontalDragEnd: (_) {
                          final target = _dragValue;
                          setState(() => _isDragging = false);
                          widget.controller.seekTo(Duration(milliseconds: (target * 1000).round()));
                          _syncWaveState();
                        },
                        onHorizontalDragCancel: () {
                          setState(() => _isDragging = false);
                          _syncWaveState();
                        },
                        child: SizedBox(
                          height: 24,
                          width: double.infinity,
                          child: ValueListenableBuilder<Color>(
                            valueListenable: widget.controller.albumAccent,
                            builder: (context, accent, _) => AnimatedBuilder(
                              animation: Listenable.merge([_phaseController, _amplitudeController]),
                              builder: (context, _) => CustomPaint(
                                painter: WavyProgressPainter(
                                  progress: progress,
                                  phase: _phaseController.value * 2 * math.pi,
                                  amplitudeFactor: _amplitudeController.value,
                                  isDragging: _isDragging,
                                  activeColor: accent,
                                  inactiveColor: Colors.white.withValues(alpha: 0.16),
                                  handleColor: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(_formatTime(maxDuration), style: timestampStyle),
          ],
        );
      },
    );
  }
}
