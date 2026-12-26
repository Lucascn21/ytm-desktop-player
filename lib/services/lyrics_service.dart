import 'dart:convert';
import 'package:http/http.dart' as http;
import 'track_utils.dart';

class LyricsService {
  static const Duration _missTtl = Duration(minutes: 10);
  final BoundedCache<String, Map<String, String>> _cache = BoundedCache(maxEntries: 150);
  final BoundedCache<String, DateTime> _missCache = BoundedCache(maxEntries: 150);
  final http.Client _client = http.Client(); // Conexión persistente Keep-Alive

  Future<Map<String, String>> getLyrics(String title, String artist) async {
    final key = '$title - $artist'.toLowerCase();
    final cached = _cache.get(key);
    if (cached != null) return cached;

    final missedAt = _missCache.get(key);
    if (missedAt != null && DateTime.now().difference(missedAt) < _missTtl) {
      return {'synced': '', 'plain': ''};
    }

    // 1. Título original exacto
    var result = await _fetchFromLrclib(title, artist);
    if (_hasLyrics(result)) {
      _cache.set(key, result);
      return result;
    }

    // 2. Título normalizado (sin paréntesis ni sufijos oficiales)
    final cleanTitle = normalizeTrackTitle(title);

    if (cleanTitle != title && cleanTitle.isNotEmpty) {
      result = await _fetchFromLrclib(cleanTitle, artist);
      if (_hasLyrics(result)) {
        _cache.set(key, result);
        return result;
      }
    }

    // 3. Búsqueda flexible en endpoint search (solo si cleanTitle no está vacío)
    if (cleanTitle.isNotEmpty) {
      result = await _searchLrclib('$cleanTitle $artist'.trim());
      if (_hasLyrics(result)) {
        _cache.set(key, result);
        return result;
      }
    }

    _missCache.set(key, DateTime.now());
    return {'synced': '', 'plain': ''};
  }

  bool _hasLyrics(Map<String, String> data) {
    return (data['synced'] ?? '').isNotEmpty || (data['plain'] ?? '').isNotEmpty;
  }

  Future<Map<String, String>> _fetchFromLrclib(String trackName, String artistName) async {
    try {
      final url = Uri.parse(
        'https://lrclib.net/api/get?artist_name=${Uri.encodeComponent(artistName)}&track_name=${Uri.encodeComponent(trackName)}',
      );
      final res = await _client.get(url, headers: {
        'User-Agent': 'YTMDesktopPlayer/1.0 (open-source desktop client)'
      }).timeout(const Duration(seconds: 5));

      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        return {
          'synced': (data['syncedLyrics'] as String?) ?? '',
          'plain': (data['plainLyrics'] as String?) ?? '',
        };
      }
    } catch (_) {}
    return {'synced': '', 'plain': ''};
  }

  Future<Map<String, String>> _searchLrclib(String query) async {
    try {
      final url = Uri.parse(
        'https://lrclib.net/api/search?q=${Uri.encodeComponent(query)}',
      );
      final res = await _client.get(url, headers: {
        'User-Agent': 'YTMDesktopPlayer/1.0 (open-source desktop client)'
      }).timeout(const Duration(seconds: 5));

      if (res.statusCode == 200) {
        final items = jsonDecode(utf8.decode(res.bodyBytes));
        if (items is List && items.isNotEmpty) {
          final top = items[0];
          return {
            'synced': (top['syncedLyrics'] as String?) ?? '',
            'plain': (top['plainLyrics'] as String?) ?? '',
          };
        }
      }
    } catch (_) {}
    return {'synced': '', 'plain': ''};
  }

  void dispose() {
    _client.close();
  }
}
