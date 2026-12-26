import 'package:flutter/material.dart';
import '../../controllers/player_controller.dart';

/// Compact mute toggle and volume slider synced with YouTube Music's WebView player.
class PlayerVolumeControl extends StatelessWidget {
  final PlayerController controller;

  const PlayerVolumeControl({super.key, required this.controller});

  IconData _iconFor(double level, bool muted) {
    if (muted || level <= 0.001) return Icons.volume_off_rounded;
    if (level < 0.5) return Icons.volume_down_rounded;
    return Icons.volume_up_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: controller.isMuted,
            builder: (context, muted, _) => ValueListenableBuilder<double>(
              valueListenable: controller.volume,
              builder: (context, level, _) => IconButton(
                tooltip: muted ? 'Unmute' : 'Mute',
                visualDensity: VisualDensity.compact,
                icon: Icon(_iconFor(level, muted), color: Colors.white70, size: 20),
                onPressed: controller.toggleMute,
              ),
            ),
          ),
          SizedBox(
            width: 96,
            child: ValueListenableBuilder<bool>(
              valueListenable: controller.isMuted,
              builder: (context, muted, _) => ValueListenableBuilder<double>(
                valueListenable: controller.volume,
                builder: (context, level, _) => SliderTheme(
                  data: SliderThemeData(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                    overlayShape: const RoundSliderOverlayShape(overlayRadius: 11),
                    activeTrackColor: Colors.white,
                    inactiveTrackColor: Colors.white.withValues(alpha: 0.2),
                    thumbColor: Colors.white,
                    overlayColor: Colors.white.withValues(alpha: 0.16),
                  ),
                  child: Slider(
                    value: muted ? 0.0 : level.clamp(0.0, 1.0),
                    min: 0.0,
                    max: 1.0,
                    onChanged: controller.setVolume,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
