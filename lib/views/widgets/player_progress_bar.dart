import 'package:flutter/material.dart';
import '../../controllers/player_controller.dart';
import '../theme/app_theme.dart';

/// Barra de progreso y tiempo de reproducción con scrubber interactivo.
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

class _PlayerProgressBarState extends State<PlayerProgressBar> {
  bool _isDragging = false;
  double _dragValue = 0.0;

  String _formatTime(double seconds) {
    if (seconds.isNaN || seconds.isInfinite || seconds < 0) return '0:00';
    final d = Duration(seconds: seconds.toInt());
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s < 10 ? '0' : ''}$s';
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

        return Row(
          children: [
            Text(_formatTime(currentPos), style: timestampStyle),
            Expanded(
              child: SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                  activeTrackColor: AppColors.brandRed,
                  inactiveTrackColor: Colors.white12,
                  thumbColor: Colors.white,
                ),
                child: Slider(
                  value: currentPos.clamp(0.0, maxDuration),
                  min: 0.0,
                  max: maxDuration,
                  onChangeStart: (v) => setState(() {
                    _isDragging = true;
                    _dragValue = v;
                  }),
                  onChanged: (v) => setState(() => _dragValue = v),
                  onChangeEnd: (v) {
                    widget.controller.seekTo(Duration(seconds: v.toInt()));
                    setState(() => _isDragging = false);
                  },
                ),
              ),
            ),
            Text(_formatTime(maxDuration), style: timestampStyle),
          ],
        );
      },
    );
  }
}
