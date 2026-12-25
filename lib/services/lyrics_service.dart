import 'dart:convert';
import 'package:http/http.dart' as http;

class LyricsService {
  final Map<String, Map<String, String>> _cache = {};
  final http.Client _client = http.Client(); // Conexión persistente Keep-Alive

  Future<Map<String, String>> getLyrics(String title, String artist) async {
    final key = '$title - $artist'.toLowerCase();
    if (_cache.containsKey(key)) return _cache[key]!;

    // 1. Título original exacto
    var result = await _fetchFromLrclib(title, artist);
    if (_hasLyrics(result)) {
      _cache[key] = result;
      return result;
    }

    // 2. Título normalizado (sin paréntesis ni sufijos oficiales)
    final cleanTitle = title
        .replaceAll(RegExp(r'\(.*?\)|\[.*?\]'), '')
        .replaceAll(RegExp(r'\b(official|video|audio|lyrics|hd|4k|feat\.?|ft\.?)\b.*', caseSensitive: false), '')
        .replaceAll("'", '')
        .replaceAll('"', '')
        .trim();

    if (cleanTitle != title && cleanTitle.isNotEmpty) {
      result = await _fetchFromLrclib(cleanTitle, artist);
      if (_hasLyrics(result)) {
        _cache[key] = result;
        return result;
      }
    }

    // 3. Búsqueda flexible en endpoint search
    result = await _searchLrclib('$cleanTitle $artist'.trim());
    if (_hasLyrics(result)) {
      _cache[key] = result;
      return result;
    }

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
