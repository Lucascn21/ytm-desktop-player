import 'package:flutter/material.dart';
import '../../controllers/player_controller.dart';
import '../theme/app_theme.dart';

/// Controles centrales de reproducción (Shuffle, Anterior, Play/Pause, Siguiente, Repeat).
class PlaybackActionControls extends StatelessWidget {
  final PlayerController controller;

  const PlaybackActionControls({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ValueListenableBuilder<bool>(
          valueListenable: controller.isShuffle,
          builder: (context, shuffle, _) => IconButton(
            tooltip: 'Shuffle',
            icon: Icon(
              Icons.shuffle_rounded,
              color: shuffle
                  ? AppColors.brandRed
                  : Colors.white.withValues(alpha: AppColors.iconInactiveAlpha),
              size: 20,
            ),
            onPressed: controller.toggleShuffle,
          ),
        ),
        IconButton(
          tooltip: 'Previous track',
          icon: const Icon(Icons.skip_previous_rounded, color: Colors.white, size: 24),
          onPressed: controller.previousTrack,
        ),
        const SizedBox(width: 8),
        ValueListenableBuilder<bool>(
          valueListenable: controller.isPlaying,
          builder: (context, isPlaying, _) {
            return Tooltip(
              message: isPlaying ? 'Pause' : 'Play',
              child: Semantics(
                button: true,
                label: isPlaying ? 'Pause' : 'Play',
                child: InkWell(
                  onTap: controller.togglePlayPause,
                  borderRadius: BorderRadius.circular(24),
                  child: AnimatedContainer(
                    duration: AppMotion.standard,
                    curve: AppMotion.spatialCurve,
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(isPlaying ? 12 : 22),
                    ),
                    child: Icon(
                      isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: Colors.black,
                      size: 26,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Next track',
          icon: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 24),
          onPressed: controller.nextTrack,
        ),
        ValueListenableBuilder<String>(
          valueListenable: controller.repeatMode,
          builder: (context, mode, _) {
            final isRepeat = mode != 'NONE';
            final isOne = mode == 'ONE';
            return IconButton(
              tooltip: isOne ? 'Repeat one' : 'Repeat all',
              icon: Icon(
                isOne ? Icons.repeat_one_rounded : Icons.repeat_rounded,
                color: isRepeat
                    ? AppColors.brandRed
                    : Colors.white.withValues(alpha: AppColors.iconInactiveAlpha),
                size: 20,
              ),
              onPressed: controller.toggleRepeat,
            );
          },
        ),
      ],
    );
  }
}
