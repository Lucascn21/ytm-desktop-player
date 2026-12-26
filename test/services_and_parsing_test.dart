import 'package:flutter_test/flutter_test.dart';
import 'package:ytm_desktop_player/domain/player_event.dart';
import 'package:ytm_desktop_player/models/song_info.dart';
import 'package:ytm_desktop_player/services/track_utils.dart';

void main() {
  group('track_utils', () {
    test('normalizeTrackTitle strips brackets, official suffixes, and quotes', () {
      expect(
        normalizeTrackTitle("Midnight City (Official Video) [HD] feat. Someone"),
        'Midnight City',
      );
      expect(normalizeTrackTitle("Don't Stop \"Now\""), 'Dont Stop Now');
      expect(normalizeTrackTitle('Simple Track'), 'Simple Track');
    });

    test('isValidHttpsImageUrl allows only non-empty https URLs with host', () {
      expect(isValidHttpsImageUrl('https://lh3.googleusercontent.com/cover.jpg'), isTrue);
      expect(isValidHttpsImageUrl(''), isFalse);
      expect(isValidHttpsImageUrl('http://example.com/cover.jpg'), isFalse);
      expect(isValidHttpsImageUrl('file:///C:/temp/a.png'), isFalse);
      expect(isValidHttpsImageUrl('not-a-url'), isFalse);
    });

    test('BoundedCache evicts least recently used entries', () {
      final cache = BoundedCache<String, int>(maxEntries: 2);
      cache.set('a', 1);
      cache.set('b', 2);
      expect(cache.get('a'), 1); // 'a' becomes MRU
      cache.set('c', 3); // evicts 'b'
      expect(cache.containsKey('b'), isFalse);
      expect(cache.get('a'), 1);
      expect(cache.get('c'), 3);
      expect(cache.length, 2);
    });
  });

  group('LyricLine.parseLrc ordering', () {
    test('sorts out-of-order LRC lines ascending by timestamp', () {
      const lrc = '''
[00:30.00] Third
[00:05.50] First
[00:15.20] Second
''';
      final parsed = LyricLine.parseLrc(lrc);
      expect(parsed.map((l) => l.text).toList(), ['First', 'Second', 'Third']);
    });
  });

  group('PlayerEvent.fromDynamic edge cases', () {
    test('handles null, malformed JSON string, and non-Map payloads safely', () {
      expect(PlayerEvent.fromDynamic(null), isNull);
      expect(PlayerEvent.fromDynamic('{bad-json'), isNull);
      expect(PlayerEvent.fromDynamic('[1,2,3]'), isNull);
      expect(PlayerEvent.fromDynamic(42), isNull);
    });

    test('returns PlayerIdleEvent when data is null or missing title', () {
      expect(PlayerEvent.fromDynamic('{"type":"track_change","data":null}'), isA<PlayerIdleEvent>());
      expect(PlayerEvent.fromDynamic({'type': 'playback_tick', 'data': {}}), isA<PlayerIdleEvent>());
    });
  });
}
