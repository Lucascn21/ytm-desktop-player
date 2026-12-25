import 'package:flutter/material.dart';
import '../../controllers/player_controller.dart';
import '../../models/song_info.dart';

/// Panel izquierdo de la vista Karaoke con carátula HD, título y metadata.
class KaraokeCoverPanel extends StatelessWidget {
  final PlayerController controller;
  final SongInfo song;

  const KaraokeCoverPanel({
    super.key,
    required this.controller,
    required this.song,
  });

  Widget _buildLikeDislikeRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ValueListenableBuilder<String>(
          valueListenable: controller.likeStatus,
          builder: (context, status, _) {
            final isLiked = status == 'LIKE';
            return IconButton(
              tooltip: isLiked ? 'Remove like' : 'Like',
              style: IconButton.styleFrom(
                backgroundColor:
                    isLiked ? const Color(0xFFFF0033).withValues(alpha: 0.15) : Colors.white.withValues(alpha: 0.05),
              ),
              icon: Icon(
                isLiked ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined,
                color: isLiked ? const Color(0xFFFF0033) : Colors.white70,
                size: 18,
              ),
              onPressed: controller.toggleLike,
            );
          },
        ),
        const SizedBox(width: 12),
        ValueListenableBuilder<String>(
          valueListenable: controller.likeStatus,
          builder: (context, status, _) {
            final isDisliked = status == 'DISLIKE';
            return IconButton(
              tooltip: isDisliked ? 'Remove dislike' : 'Dislike',
              style: IconButton.styleFrom(
                backgroundColor:
                    isDisliked ? Colors.white.withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.05),
              ),
              icon: Icon(
                isDisliked ? Icons.thumb_down_alt_rounded : Icons.thumb_down_alt_outlined,
                color: isDisliked ? Colors.white : Colors.white54,
                size: 18,
              ),
              onPressed: controller.toggleDislike,
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.redAccent.withValues(alpha: 0.18),
                blurRadius: 36,
                spreadRadius: 4,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.6),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.network(
              song.coverUrl,
              width: 280,
              height: 280,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 280,
                height: 280,
                color: Colors.white10,
                child: const Icon(Icons.music_note, size: 72, color: Colors.white24),
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          song.title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
        ),
        const SizedBox(height: 8),
        Text(
          song.artist,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: Colors.white.withValues(alpha: 0.6)),
        ),
        const SizedBox(height: 14),
        _buildLikeDislikeRow(),
        ValueListenableBuilder<bool>(
          valueListenable: controller.isLoadingLyrics,
          builder: (context, isLoading, _) {
            if (!isLoading) return const SizedBox.shrink();
            return const Padding(
              padding: EdgeInsets.only(top: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFFF0033)),
                  ),
                  SizedBox(width: 8),
                  Text('Syncing lyrics...', style: TextStyle(fontSize: 12, color: Colors.white38)),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
