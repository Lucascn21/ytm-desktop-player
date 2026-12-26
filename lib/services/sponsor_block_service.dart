import 'dart:convert';
import 'package:http/http.dart' as http;
import 'track_utils.dart';

/// A SponsorBlock segment interval in seconds.
class SkipSegment {
  final double start;
  final double end;
  final String category;

  const SkipSegment({
    required this.start,
    required this.end,
    required this.category,
  });
}

/// Fetches non-music skip segments (e.g., intros, outros, off-topic music video sections)
/// from the public SponsorBlock API.
class SponsorBlockService {
  static const List<String> defaultCategories = [
    'music_offtopic',
    'sponsor',
    'intro',
    'outro',
  ];

  final BoundedCache<String, List<SkipSegment>> _cache = BoundedCache(maxEntries: 150);
  final http.Client _client;

  SponsorBlockService({http.Client? client}) : _client = client ?? http.Client();

  static String? extractVideoId(String trackUrl) {
    final uri = Uri.tryParse(trackUrl.trim());
    if (uri == null || uri.scheme != 'https' || uri.host != 'music.youtube.com') return null;
    if (uri.path != '/watch') return null;
    final v = uri.queryParameters['v'] ?? '';
    return RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(v) ? v : null;
  }

  static List<SkipSegment> parseSegments(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) return const [];
      final segments = <SkipSegment>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        final pair = item['segment'];
        if (pair is! List || pair.length < 2) continue;
        final start = pair[0] is num ? (pair[0] as num).toDouble() : double.nan;
        final end = pair[1] is num ? (pair[1] as num).toDouble() : double.nan;
        final category = (item['category'] ?? '').toString();
        if (start.isFinite && end.isFinite && start >= 0 && end > start + 1.0) {
          segments.add(SkipSegment(start: start, end: end, category: category));
        }
      }
      segments.sort((a, b) => a.start.compareTo(b.start));
      return segments;
    } catch (_) {
      return const [];
    }
  }

  static SkipSegment? findActiveSegment(List<SkipSegment> segments, double position) {
    for (final seg in segments) {
      if (position >= seg.start && position < seg.end - 0.5) {
        return seg;
      }
    }
    return null;
  }

  Future<List<SkipSegment>> getSegments(String videoId) async {
    final cached = _cache.get(videoId);
    if (cached != null) return cached;

    try {
      final categoriesJson = Uri.encodeComponent(jsonEncode(defaultCategories));
      final url = Uri.parse(
        'https://sponsor.ajay.app/api/skipSegments?videoID=${Uri.encodeComponent(videoId)}&categories=$categoriesJson',
      );
      final res = await _client.get(url, headers: {
        'User-Agent': 'YTMDesktopPlayer/1.1 (open-source desktop client)',
      }).timeout(const Duration(seconds: 4));

      if (res.statusCode == 200) {
        final parsed = parseSegments(utf8.decode(res.bodyBytes));
        _cache.set(videoId, parsed);
        return parsed;
      }
      if (res.statusCode == 404) {
        _cache.set(videoId, const []);
        return const [];
      }
    } catch (_) {}
    return const [];
  }

  void dispose() {
    _client.close();
  }
}
