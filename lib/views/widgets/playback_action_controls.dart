import 'package:flutter/material.dart';
import '../../controllers/player_controller.dart';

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
              color: shuffle ? const Color(0xFFFF0033) : Colors.white38,
              size: 20,
            ),
            onPressed: controller.toggleShuffle,
          ),
        ),
        IconButton(
          icon: const Icon(Icons.skip_previous_rounded, color: Colors.white, size: 24),
          onPressed: controller.previousTrack,
        ),
        const SizedBox(width: 8),
        ValueListenableBuilder<bool>(
          valueListenable: controller.isPlaying,
          builder: (context, isPlaying, _) {
            return InkWell(
              onTap: controller.togglePlayPause,
              borderRadius: BorderRadius.circular(24),
              child: Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                child: Icon(
                  isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: Colors.black,
                  size: 24,
                ),
              ),
            );
          },
        ),
        const SizedBox(width: 8),
        IconButton(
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
                color: isRepeat ? const Color(0xFFFF0033) : Colors.white38,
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
