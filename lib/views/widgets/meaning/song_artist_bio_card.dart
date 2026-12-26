import 'package:flutter/material.dart';
import '../../../models/song_meaning.dart';
import '../../theme/app_theme.dart';

/// Tarjeta editorial para la biografía e historia del artista principal.
class SongArtistBioCard extends StatelessWidget {
  final SongMeaning meaning;

  const SongArtistBioCard({super.key, required this.meaning});

  @override
  Widget build(BuildContext context) {
    if (meaning.artistBio.isEmpty) return const SizedBox.shrink();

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
              if (meaning.artistImageUrl.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.network(
                    meaning.artistImageUrl,
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => const CircleAvatar(
                      radius: 24,
                      backgroundColor: Colors.white10,
                      child: Icon(Icons.person, color: Colors.white38),
                    ),
                  ),
                ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'About ${meaning.artistName.isNotEmpty ? meaning.artistName : "the Artist"}',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Biography & Musical Background',
                      style: TextStyle(
                        fontSize: 12,
                        height: 16 / 12,
                        color: Colors.white.withValues(alpha: AppColors.textMutedAlpha),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SelectableText(
            meaning.artistBio,
            style: TextStyle(
              fontSize: 14,
              height: 1.7,
              color: Colors.white.withValues(alpha: 0.82),
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
