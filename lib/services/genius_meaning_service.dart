import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/song_meaning.dart';

/// Servicio de extracción del significado, historia, créditos y biografía mediante Genius.
/// 100% público, programático y sin necesidad de API keys por parte del usuario final.
class GeniusMeaningService {
  final Map<String, SongMeaning> _cache = {};
  final http.Client _client = http.Client();

  static const Map<String, String> _headers = {
    'User-Agent': 'YTMDesktopPlayer/1.0 (open-source desktop client)',
    'Accept': 'application/json',
  };

  Future<SongMeaning> getMeaning(String title, String artist) async {
    final key = '$title - $artist'.toLowerCase();
    if (_cache.containsKey(key)) return _cache[key]!;

    final cleanTitle = title
        .replaceAll(RegExp(r'\(.*?\)|\[.*?\]'), '')
        .replaceAll(RegExp(r'\b(official|video|audio|lyrics|hd|4k|feat\.?|ft\.?)\b.*', caseSensitive: false), '')
        .replaceAll("'", '')
        .replaceAll('"', '')
        .trim();

    try {
      final query = Uri.encodeComponent('$cleanTitle $artist'.trim());
      final searchUrl = Uri.parse('https://genius.com/api/search/multi?q=$query');

      final searchRes = await _client.get(searchUrl, headers: _headers).timeout(const Duration(seconds: 5));
      if (searchRes.statusCode != 200) return SongMeaning.empty;

      final searchData = jsonDecode(utf8.decode(searchRes.bodyBytes));
      final sections = (searchData['response']?['sections'] as List?) ?? [];

      int? songId;
      for (final sec in sections) {
        if (sec is Map && (sec['type'] == 'song' || sec['type'] == 'top_hit')) {
          final hits = (sec['hits'] as List?) ?? [];
          for (final hit in hits) {
            if (hit is Map && hit['result'] != null) {
              final res = hit['result'] as Map;
              final hitId = res['id'] as int?;
              if (hitId != null) {
                songId = hitId;
                break;
              }
            }
          }
        }
        if (songId != null) break;
      }

      if (songId == null) return SongMeaning.empty;

      // 1. Detalle de la canción
      final songUrl = Uri.parse('https://genius.com/api/songs/$songId?text_format=plain');
      final songRes = await _client.get(songUrl, headers: _headers).timeout(const Duration(seconds: 5));
      if (songRes.statusCode != 200) return SongMeaning.empty;

      final songData = jsonDecode(utf8.decode(songRes.bodyBytes));
      final song = songData['response']?['song'] as Map<String, dynamic>?;
      if (song == null) return SongMeaning.empty;

      final desc = (song['description']?['plain'] as String?)?.trim() ?? '';
      final releaseDate = (song['release_date_for_display'] as String?)?.trim() ?? '';
      final geniusUrl = (song['url'] as String?)?.trim() ?? '';

      final albumName = (song['album']?['name'] as String?)?.trim() ?? '';
      final albumCoverUrl = (song['album']?['cover_art_url'] as String?) ?? (song['song_art_image_url'] as String?) ?? '';

      final pageviews = (song['stats']?['pageviews'] as int?) ?? 0;

      final tagsList = (song['tags'] as List?) ?? [];
      final genres = tagsList
          .map((t) => t['name']?.toString() ?? '')
          .where((name) =>
              name.isNotEmpty &&
              !name.toLowerCase().contains('english') &&
              !name.toLowerCase().contains('usa') &&
              !name.toLowerCase().contains('mexico'))
          .toList();

      final producersList = (song['producer_artists'] as List?) ?? [];
      final producers = producersList.map((p) => p['name']?.toString() ?? '').where((n) => n.isNotEmpty).join(', ');

      final writersList = (song['writer_artists'] as List?) ?? [];
      final writers = writersList.map((w) => w['name']?.toString() ?? '').where((n) => n.isNotEmpty).join(', ');

      final perfList = (song['custom_performances'] as List?) ?? [];
      final performances = <String>[];
      for (final perf in perfList) {
        if (perf is Map) {
          final label = perf['label']?.toString() ?? '';
          final artists = ((perf['artists'] as List?) ?? [])
              .map((a) => a['name']?.toString() ?? '')
              .where((n) => n.isNotEmpty)
              .join(', ');
          if (label.isNotEmpty && artists.isNotEmpty) {
            performances.add('$label: $artists');
          }
        }
      }

      final relationships = (song['song_relationships'] as List?) ?? [];
      final samples = <String>[];
      final sampledIn = <String>[];
      for (final rel in relationships) {
        if (rel is Map) {
          final type = rel['relationship_type']?.toString() ?? '';
          final relSongs = (rel['songs'] as List?) ?? [];
          for (final rs in relSongs) {
            final t = rs['title']?.toString() ?? '';
            final a = rs['primary_artist']?['name']?.toString() ?? '';
            if (t.isNotEmpty) {
              final item = a.isNotEmpty ? '$t ($a)' : t;
              if (type == 'samples') samples.add(item);
              if (type == 'sampled_in') sampledIn.add(item);
            }
          }
        }
      }

      final artistId = song['primary_artist']?['id'] as int?;
      final artistName = (song['primary_artist']?['name'] as String?)?.trim() ?? '';
      var artistImageUrl = (song['primary_artist']?['image_url'] as String?)?.trim() ?? '';

      // 2. Detalle del artista y biografía
      String artistBio = '';
      if (artistId != null) {
        try {
          final artistUrl = Uri.parse('https://genius.com/api/artists/$artistId?text_format=plain');
          final artistRes = await _client.get(artistUrl, headers: _headers).timeout(const Duration(seconds: 4));
          if (artistRes.statusCode == 200) {
            final artistData = jsonDecode(utf8.decode(artistRes.bodyBytes));
            final artistObj = artistData['response']?['artist'] as Map<String, dynamic>?;
            artistBio = (artistObj?['description']?['plain'] as String?)?.trim() ?? '';
            if (artistImageUrl.isEmpty) {
              artistImageUrl = (artistObj?['image_url'] as String?)?.trim() ?? '';
            }
          }
        } catch (_) {}
      }

      final meaning = SongMeaning(
        description: desc,
        releaseDate: releaseDate,
        albumName: albumName,
        albumCoverUrl: albumCoverUrl,
        genres: genres,
        pageviews: pageviews,
        producers: producers,
        writers: writers,
        performances: performances,
        artistName: artistName,
        artistBio: artistBio,
        artistImageUrl: artistImageUrl,
        samples: samples,
        sampledIn: sampledIn,
        geniusUrl: geniusUrl,
      );

      _cache[key] = meaning;
      return meaning;
    } catch (_) {
      return SongMeaning.empty;
    }
  }

  void dispose() {
    _client.close();
  }
}
