import 'package:flutter/material.dart';
import '../views/theme/app_theme.dart';
import 'track_utils.dart';

/// Extracts and caches an album accent color from HTTPS artwork using Material 3's
/// built-in `ColorScheme.fromImageProvider` (zero extra dependencies).
class AlbumColorService {
  final BoundedCache<String, Color> _cache = BoundedCache(maxEntries: 60);

  Future<Color> extractAccent(String coverUrl) async {
    if (!isValidHttpsImageUrl(coverUrl)) return AppColors.brandRed;
    final key = coverUrl.trim();
    final cached = _cache.get(key);
    if (cached != null) return cached;

    try {
      final scheme = await ColorScheme.fromImageProvider(
        provider: NetworkImage(key),
        brightness: Brightness.dark,
      ).timeout(const Duration(seconds: 4));

      // Keep high luminance/chroma so the wavy bar and glow read crisply on dark surfaces.
      final hsl = HSLColor.fromColor(scheme.primary);
      final tuned = hsl
          .withLightness(hsl.lightness.clamp(0.48, 0.68))
          .withSaturation(hsl.saturation.clamp(0.45, 0.90))
          .toColor();
      _cache.set(key, tuned);
      return tuned;
    } catch (_) {
      return AppColors.brandRed;
    }
  }
}
