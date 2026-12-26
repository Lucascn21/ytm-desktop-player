import 'package:flutter/material.dart';
import '../../controllers/player_controller.dart';
import '../../models/song_info.dart';
import '../../services/track_utils.dart';
import '../theme/app_theme.dart';
import 'playback_action_controls.dart';
import 'player_like_button.dart';
import 'player_progress_bar.dart';
import 'player_volume_control.dart';

/// Barra inferior de control de reproducción estilo Spotify/YouTube Music adaptativa.
class BottomPlayerBar extends StatelessWidget {
  final PlayerController controller;
  final SongInfo song;

  const BottomPlayerBar({super.key, required this.controller, required this.song});

  Widget _buildCoverAndTitle(BuildContext context, {bool compact = false}) {
    final coverSize = compact ? 38.0 : 48.0;
    final hasValidCover = isValidHttpsImageUrl(song.coverUrl);

    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final decodeSize = (coverSize * pixelRatio).round();

    return Row(
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: hasValidCover
              ? Image.network(
                  song.coverUrl,
                  width: coverSize,
                  height: coverSize,
                  cacheWidth: decodeSize,
                  cacheHeight: decodeSize,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(width: coverSize, height: coverSize, color: Colors.white10),
                )
              : Container(
                  width: coverSize,
                  height: coverSize,
                  color: Colors.white10,
                  child: Icon(Icons.music_note_rounded, size: 20, color: Colors.white.withValues(alpha: AppColors.iconSubtleAlpha)),
                ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 20 / 14,
                        letterSpacing: 0.1,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  PlayerLikeButton(controller: controller),
                ],
              ),
              Text(
                song.artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  height: 16 / 11,
                  letterSpacing: 0.5,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: AppColors.textMutedAlpha),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PlayerProgressBar(controller: controller, maxDuration: song.duration),
        Row(
          children: [
            Expanded(child: _buildCoverAndTitle(context, compact: true)),
            IconButton(
              tooltip: 'Previous track',
              icon: const Icon(Icons.skip_previous_rounded, color: Colors.white70, size: 22),
              onPressed: controller.previousTrack,
            ),
            ValueListenableBuilder<bool>(
              valueListenable: controller.isPlaying,
              builder: (context, playing, _) => IconButton(
                tooltip: playing ? 'Pause' : 'Play',
                icon: Icon(playing ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                    color: Colors.white, size: 30),
                onPressed: controller.togglePlayPause,
              ),
            ),
            IconButton(
              tooltip: 'Next track',
              icon: const Icon(Icons.skip_next_rounded, color: Colors.white70, size: 22),
              onPressed: controller.nextTrack,
            ),
            ValueListenableBuilder<bool>(
              valueListenable: controller.isMuted,
              builder: (context, muted, _) => IconButton(
                tooltip: muted ? 'Unmute' : 'Mute',
                icon: Icon(muted ? Icons.volume_off_rounded : Icons.volume_up_rounded, color: Colors.white70, size: 20),
                onPressed: controller.toggleMute,
              ),
            ),
            IconButton(
              tooltip: 'Back to web player',
              icon: const Icon(Icons.open_in_browser_rounded, color: Colors.white70, size: 20),
              onPressed: controller.toggleKaraoke,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDesktopLayout(BuildContext context) {
    return Row(
      children: [
        SizedBox(width: 250, child: _buildCoverAndTitle(context)),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              PlaybackActionControls(controller: controller),
              PlayerProgressBar(controller: controller, maxDuration: song.duration),
            ],
          ),
        ),
        SizedBox(
          width: 210,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              PlayerVolumeControl(controller: controller),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Back to web player',
                icon: const Icon(Icons.open_in_browser_rounded, color: Colors.white70, size: 20),
                onPressed: controller.toggleKaraoke,
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceBar,
        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.06), width: 1)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return constraints.maxWidth < 650
              ? _buildMobileLayout(context)
              : SizedBox(height: 84, child: _buildDesktopLayout(context));
        },
      ),
    );
  }
}
