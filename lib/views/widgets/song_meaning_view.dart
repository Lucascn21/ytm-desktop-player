import 'package:flutter/material.dart';
import '../../controllers/player_controller.dart';
import '../../models/song_info.dart';
import '../../models/song_meaning.dart';
import '../theme/app_theme.dart';
import 'meaning/song_artist_bio_card.dart';
import 'meaning/song_connections_card.dart';
import 'meaning/song_credits_card.dart';
import 'meaning/song_story_card.dart';

/// Vista editorial moderna para significado, historia y créditos de la canción.
/// Diseñada con estética glassmorphic y aislada mediante RepaintBoundary.
class SongMeaningView extends StatelessWidget {
  final PlayerController controller;
  final SongInfo song;

  const SongMeaningView({
    super.key,
    required this.controller,
    required this.song,
  });

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.geniusYellow),
          ),
          SizedBox(height: 16),
          Text(
            'Searching story and editorial context on Genius...',
            style: TextStyle(color: Colors.white70, fontSize: 14, height: 20 / 14),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.auto_stories_outlined,
            size: 48,
            color: Colors.white.withValues(alpha: AppColors.iconSubtleAlpha),
          ),
          const SizedBox(height: 14),
          Text(
            'No story found yet for "${song.title}".',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 14),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white70,
              side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 16),
            label: const Text('Retry'),
            onPressed: () => controller.fetchMeaning(song.title, song.artist),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder<bool>(
        valueListenable: controller.isLoadingMeaning,
        builder: (context, isLoading, _) {
          if (isLoading) return _buildLoading();

          return ValueListenableBuilder<SongMeaning?>(
            valueListenable: controller.currentMeaning,
            builder: (context, meaning, _) {
              if (meaning == null || !meaning.hasContent) return _buildEmptyState();

              return ShaderMask(
                shaderCallback: (Rect bounds) {
                  return const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.white, Colors.white, Colors.transparent],
                    stops: [0.0, 0.03, 0.95, 1.0],
                  ).createShader(bounds);
                },
                blendMode: BlendMode.dstIn,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SongStoryCard(meaning: meaning),
                      SongArtistBioCard(meaning: meaning),
                      SongCreditsCard(meaning: meaning),
                      SongConnectionsCard(meaning: meaning),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
