import 'package:flutter_test/flutter_test.dart';
import 'package:ytm_desktop_player/services/sponsor_block_service.dart';

void main() {
  group('SponsorBlockService', () {
    test('extractVideoId accepts only valid YouTube Music watch URLs', () {
      expect(
        SponsorBlockService.extractVideoId('https://music.youtube.com/watch?v=dQw4w9WgXcQ'),
        'dQw4w9WgXcQ',
      );
      expect(SponsorBlockService.extractVideoId('https://evil.com/watch?v=dQw4w9WgXcQ'), isNull);
      expect(SponsorBlockService.extractVideoId('https://music.youtube.com/watch?v=short'), isNull);
      expect(SponsorBlockService.extractVideoId(''), isNull);
    });

    test('parseSegments filters invalid entries and sorts ascending', () {
      const raw = '''
[
  {"segment": [120.5, 138.0], "category": "outro"},
  {"segment": [5.0, 5.2], "category": "too_short"},
  {"segment": [0.0, 14.5], "category": "music_offtopic"},
  {"segment": "bad", "category": "invalid"}
]
''';
      final segments = SponsorBlockService.parseSegments(raw);
      expect(segments.length, 2);
      expect(segments.first.category, 'music_offtopic');
      expect(segments.last.category, 'outro');
    });

    test('findActiveSegment matches only inside segment bounds', () {
      const segments = [
        SkipSegment(start: 10.0, end: 25.0, category: 'intro'),
      ];
      expect(SponsorBlockService.findActiveSegment(segments, 5.0), isNull);
      expect(SponsorBlockService.findActiveSegment(segments, 12.0)?.end, 25.0);
      expect(SponsorBlockService.findActiveSegment(segments, 24.8), isNull);
      expect(SponsorBlockService.findActiveSegment(segments, 30.0), isNull);
    });
  });
}
