import 'package:flutter/material.dart';
import '../../../models/song_meaning.dart';
import '../../theme/app_theme.dart';

/// Tarjeta editorial para la historia, significado y fecha de la canción.
class SongStoryCard extends StatelessWidget {
  final SongMeaning meaning;

  const SongStoryCard({super.key, required this.meaning});

  @override
  Widget build(BuildContext context) {
    if (meaning.description.isEmpty || meaning.description == '?') {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF16171E).withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFCC00).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFFCC00).withValues(alpha: 0.35)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.verified_rounded, size: 14, color: Color(0xFFFFCC00)),
                    SizedBox(width: 5),
                    Text(
                      'Genius Verified Story',
                      style: TextStyle(
                        color: AppColors.geniusYellow,
                        fontSize: 11,
                        height: 16 / 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (meaning.releaseDate.isNotEmpty)
                Text(
                  meaning.releaseDate,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: AppColors.textMutedAlpha),
                    fontSize: 12,
                    height: 16 / 12,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          SelectableText(
            meaning.description,
            style: TextStyle(
              fontSize: 16,
              height: 1.65,
              color: Colors.white.withValues(alpha: 0.92),
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
