import 'package:flutter/material.dart';
import '../../../models/song_meaning.dart';
import '../../theme/app_theme.dart';

/// Tarjeta estructurada para créditos de composición, producción e instrumentación.
class SongCreditsCard extends StatelessWidget {
  final SongMeaning meaning;

  const SongCreditsCard({super.key, required this.meaning});

  Widget _buildCreditRow(IconData icon, String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.white.withValues(alpha: 0.5)),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: TextStyle(
                      fontSize: 14,
                      height: 20 / 14,
                      color: Colors.white.withValues(alpha: AppColors.textMutedAlpha),
                    ),
                  ),
                  TextSpan(
                    text: value,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasCredits = meaning.writers.isNotEmpty ||
        meaning.producers.isNotEmpty ||
        meaning.performances.isNotEmpty ||
        meaning.albumName.isNotEmpty;

    if (!hasCredits) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF16171E).withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.badge_outlined, size: 16, color: AppColors.brandRed.withValues(alpha: 0.85)),
              const SizedBox(width: 8),
              const Text(
                'Credits & Production',
                style: TextStyle(
                  fontSize: 16,
                  height: 24 / 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (meaning.albumName.isNotEmpty)
            _buildCreditRow(Icons.album_rounded, 'Album', meaning.albumName),
          _buildCreditRow(Icons.draw_rounded, 'Writing & Lyrics', meaning.writers),
          _buildCreditRow(Icons.speaker_group_rounded, 'Production', meaning.producers),
          for (final perf in meaning.performances)
            _buildCreditRow(Icons.mic_external_on_rounded, 'Arrangements', perf),
        ],
      ),
    );
  }
}
