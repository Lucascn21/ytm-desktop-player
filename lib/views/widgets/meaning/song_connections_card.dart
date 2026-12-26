import 'dart:io';
import 'package:flutter/material.dart';
import '../../../models/song_meaning.dart';
import '../../theme/app_theme.dart';

/// Tarjeta de géneros, métricas de visitas y conexiones musicales (samples y remixes).
class SongConnectionsCard extends StatelessWidget {
  final SongMeaning meaning;

  const SongConnectionsCard({super.key, required this.meaning});

  static bool isAllowedExternalUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty) return false;
    final host = uri.host.toLowerCase();
    return host == 'genius.com' || host == 'www.genius.com';
  }

  Future<void> _openGeniusUrl(String url) async {
    if (!isAllowedExternalUrl(url)) return;
    final safeUri = Uri.parse(url.trim());
    try {
      if (Platform.isWindows) {
        await Process.run('explorer.exe', [safeUri.toString()]);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final hasGenres = meaning.genres.isNotEmpty;
    final hasSamples = meaning.samples.isNotEmpty || meaning.sampledIn.isNotEmpty;
    if (!hasGenres && !hasSamples && meaning.pageviews <= 0 && meaning.geniusUrl.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasGenres) ...[
            const Text(
              'Genres & Tags',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final g in meaning.genres)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    child: Text(
                      g,
                      style: TextStyle(
                        fontSize: 11,
                        height: 16 / 11,
                        letterSpacing: 0.5,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          if (hasSamples) ...[
            const Text(
              'Musical Connections',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 8),
            for (final s in meaning.samples)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('• Samples: $s', style: const TextStyle(fontSize: 12, color: Colors.white60)),
              ),
            for (final s in meaning.sampledIn)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('• Sampled in: $s', style: const TextStyle(fontSize: 12, color: Colors.white60)),
              ),
            const SizedBox(height: 16),
          ],
          Row(
            children: [
              if (meaning.pageviews > 0)
                Row(
                  children: [
                    Icon(
                      Icons.visibility_outlined,
                      size: 14,
                      color: Colors.white.withValues(alpha: AppColors.textMutedAlpha),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${meaning.pageviews} views on Genius',
                      style: TextStyle(
                        fontSize: 12,
                        height: 16 / 12,
                        color: Colors.white.withValues(alpha: AppColors.textMutedAlpha),
                      ),
                    ),
                  ],
                ),
              const Spacer(),
              if (meaning.geniusUrl.isNotEmpty)
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.geniusYellow,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  ),
                  onPressed: () => _openGeniusUrl(meaning.geniusUrl),
                  icon: const Icon(Icons.open_in_new_rounded, size: 14),
                  label: const Text('View on Genius', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
