import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ytm_desktop_player/controllers/pill_controller.dart';
import 'package:ytm_desktop_player/controllers/player_controller.dart';
import 'package:ytm_desktop_player/domain/player_event.dart';
import 'package:ytm_desktop_player/models/song_info.dart';
import 'package:ytm_desktop_player/models/song_meaning.dart';
import 'package:ytm_desktop_player/services/discord_service.dart';
import 'package:ytm_desktop_player/services/ytm_bridge.dart';
import 'package:ytm_desktop_player/views/widgets/meaning/song_connections_card.dart';

void main() {
  group('PlayerEvent Pattern Matching & Parsing Tests', () {
    test('Correctly parses track_change into TrackChangeEvent', () {
      final json = {
        'type': 'track_change',
        'data': {
          'title': 'Midnight City',
          'artist': 'M83',
          'album': 'Hurry Up, We\'re Dreaming',
          'coverUrl': 'https://example.com/cover.jpg',
          'duration': 244.0,
          'position': 0.0,
          'isPlaying': true,
        }
      };

      final event = PlayerEvent.fromDynamic(json);
      expect(event, isA<TrackChangeEvent>());

      if (event is TrackChangeEvent) {
        expect(event.title, 'Midnight City');
        expect(event.artist, 'M83');
        expect(event.duration, 244.0);
        expect(event.isPlaying, isTrue);
        expect(event.likeStatus, 'INDIFFERENT');
        expect(event.isShuffle, isFalse);
        expect(event.repeatMode, 'NONE');
      }
    });

    test('Correctly parses playback_tick into PlaybackTickEvent', () {
      final json = {
        'type': 'playback_tick',
        'data': {
          'title': 'Midnight City',
          'artist': 'M83',
          'album': 'Hurry Up, We\'re Dreaming',
          'coverUrl': 'https://example.com/cover.jpg',
          'duration': 244.0,
          'position': 45.2,
          'isPlaying': true,
        }
      };

      final event = PlayerEvent.fromDynamic(json);
      expect(event, isA<PlaybackTickEvent>());

      if (event is PlaybackTickEvent) {
        expect(event.position, 45.2);
        expect(event.isPlaying, isTrue);
      }
    });

    test('Returns PlayerIdleEvent on empty title or unknown type', () {
      final json = {'type': 'unknown', 'data': {'title': ''}};
      final event = PlayerEvent.fromDynamic(json);
      expect(event, isA<PlayerIdleEvent>());
    });
  });

  group('Lyrics and SongInfo Model Tests', () {
    test('Correctly parses LRC timestamps and calculates active lyric index', () {
      const sampleLrc = '''
[00:10.50] Primera linea de prueba
[00:20.00] Segunda linea de prueba
[00:30.00] Tercera linea de prueba
''';
      final song = SongInfo(
        title: 'Test Song',
        artist: 'Test Artist',
        album: 'Test Album',
        coverUrl: '',
        duration: 60.0,
        position: 0.0,
        isPlaying: true,
        syncedLyrics: sampleLrc,
      );

      expect(song.lyrics.length, 3);
      expect(song.lyrics[0].text, 'Primera linea de prueba');
      expect(song.lyrics[0].timestamp.inMilliseconds, 10500);

      // A los 5 segundos: antes de la primera línea
      song.position = 5.0;
      expect(song.currentLyricIndex, -1);

      // A los 12 segundos: primera línea activa
      song.position = 12.0;
      expect(song.currentLyricIndex, 0);

      // A los 25 segundos: segunda línea activa
      song.position = 25.0;
      expect(song.currentLyricIndex, 1);

      // A los 35 segundos: tercera línea activa
      song.position = 35.0;
      expect(song.currentLyricIndex, 2);
    });

    test('SongInfo.copyWith produces a distinct instance that triggers ValueNotifier listeners', () {
      final song = SongInfo(
        title: 'Original Title',
        artist: 'Original Artist',
        album: 'Album',
        coverUrl: '',
        duration: 120.0,
        position: 0.0,
        isPlaying: false,
      );

      final updated = song.copyWith(syncedLyrics: '[00:05.00] New Lyrics');
      expect(identical(song, updated), isFalse);
      expect(updated.lyrics.length, 1);
      expect(updated.lyrics[0].text, 'New Lyrics');
    });
  });

  group('PillController Clamping & Drag Tests', () {
    test('Clamps pill position safely within window boundaries', () {
      final pill = PillController();
      const windowSize = Size(1000, 800);

      pill.ensureInitialized(windowSize);
      expect(pill.position.value, isNotNull);

      // Arrastrar fuera por la izquierda/arriba (valores negativos)
      pill.onPanUpdate(const Offset(-2000, -2000), windowSize);
      expect(pill.position.value!.dx, PillController.margin);
      expect(pill.position.value!.dy, PillController.margin);

      // Arrastrar fuera por la derecha/abajo (valores gigantescos)
      pill.onPanUpdate(const Offset(5000, 5000), windowSize);
      expect(pill.position.value!.dx, windowSize.width - PillController.pillWidth - PillController.margin);
      expect(pill.position.value!.dy, windowSize.height - PillController.pillHeight - PillController.margin);

      pill.dispose();
    });
  });

  group('SongMeaning Model Tests', () {
    test('hasContent returns true when description is meaningful', () {
      const meaning = SongMeaning(
        description: 'Esta canción fue compuesta como homenaje...',
        releaseDate: 'October 2011',
        albumName: 'Hurry Up, We\'re Dreaming',
        genres: ['Electronic', 'Synthpop'],
        pageviews: 12500,
        producers: 'Anthony Gonzalez',
        writers: 'Anthony Gonzalez, Morgan Kibby',
        artistName: 'M83',
        artistBio: 'M83 is a French electronic music project formed in Antibes...',
        geniusUrl: 'https://genius.com/sample',
      );
      expect(meaning.hasContent, isTrue);
      expect(meaning.releaseDate, 'October 2011');
      expect(meaning.producers, 'Anthony Gonzalez');
      expect(meaning.albumName, 'Hurry Up, We\'re Dreaming');
      expect(meaning.genres.length, 2);
      expect(meaning.pageviews, 12500);
      expect(meaning.artistName, 'M83');
      expect(meaning.artistBio.isNotEmpty, isTrue);
    });

    test('hasContent returns false for empty or placeholder description without other fields', () {
      expect(SongMeaning.empty.hasContent, isFalse);
      const questionMeaning = SongMeaning(description: '?');
      expect(questionMeaning.hasContent, isFalse);
      const whitespaceMeaning = SongMeaning(description: '   ');
      expect(whitespaceMeaning.hasContent, isFalse);
    });
  });

  group('YTMBridge Keyboard Hook Tests', () {
    test('injectionScript includes Spacebar play/pause handler excluding search inputs', () {
      expect(YTMBridge.injectionScript.contains('__ytmSpaceHooked'), isTrue);
      expect(YTMBridge.injectionScript.contains('ytmusic-search-box'), isTrue);
      expect(YTMBridge.injectionScript.contains('#play-pause-button'), isTrue);
    });

    test('injectionScript routes wheel scrolling using tracked cursor coordinates', () {
      expect(YTMBridge.injectionScript.contains('__ytmSidebarWheelHooked'), isTrue);
      expect(YTMBridge.injectionScript.contains('__ytmMouseX'), isTrue);
      expect(YTMBridge.injectionScript.contains('elementsFromPoint'), isTrue);
    });

    test('injectionScript guards against iframes and non-YTM origins', () {
      expect(YTMBridge.injectionScript.contains('window.top !== window.self'), isTrue);
      expect(YTMBridge.injectionScript.contains("location.origin !== 'https://music.youtube.com'"), isTrue);
    });

    test('injectionScript keys track_change strictly on title and artist', () {
      expect(YTMBridge.injectionScript.contains("const sig = info.title + '|' + info.artist;"), isTrue);
    });

    test('parses and clamps volume and mute fields in PlayerEvent', () {
      final event = PlayerEvent.fromDynamic({
        'type': 'playback_tick',
        'data': {
          'title': 'Song',
          'artist': 'Artist',
          'volume': 1.8,
          'isMuted': true,
        },
      });
      expect(event, isA<PlaybackTickEvent>());
      final tick = event as PlaybackTickEvent;
      expect(tick.volume, 1.0);
      expect(tick.isMuted, isTrue);

      final nanEvent = PlayerEvent.fromDynamic({
        'type': 'track_change',
        'data': {'title': 'Song', 'artist': 'Artist', 'volume': 'bad'},
      }) as TrackChangeEvent;
      expect(nanEvent.volume, 1.0);
      expect(nanEvent.isMuted, isFalse);

      expect(YTMBridge.setVolumeScript(0.5).contains('const vol = 0.5;'), isTrue);
      expect(YTMBridge.setVolumeScript(-2.0).contains('const vol = 0.0;'), isTrue);
      expect(YTMBridge.toggleMuteScript.contains('v.muted = !v.muted'), isTrue);
    });

    test('injectionScript prefers monotonic video.currentTime over .time-info rounding', () {
      expect(YTMBridge.injectionScript.contains('position = video.currentTime;'), isTrue);
      expect(YTMBridge.injectionScript.contains('video.currentTime - Math.floor(position)'), isFalse);
    });
  });

  group('DiscordService Agnostic Defaults Tests', () {
    test('defaults to empty clientId and stays disabled when not configured', () {
      expect(DiscordService.defaultClientId, isEmpty);
      final service = DiscordService();
      service.initialize('');
      expect(service.isConnected, isFalse);
      expect(service.isEnabled, isFalse);
      service.dispose();
    });

    test('truncateUtf8 respects byte limit without splitting emojis', () {
      final res = DiscordService.truncateUtf8('🎵' * 40, 10);
      expect(res.length, 4); // 2 emojis = 8 bytes (4 UTF-16 units)
    });
  });

  group('Security & Config Parsing Tests', () {
    test('isAllowedExternalUrl allows only https genius.com URLs', () {
      expect(SongConnectionsCard.isAllowedExternalUrl('https://genius.com/test-song-lyrics'), isTrue);
      expect(SongConnectionsCard.isAllowedExternalUrl('https://www.genius.com/test'), isTrue);
      expect(SongConnectionsCard.isAllowedExternalUrl('https://evil.com/x&calc.exe'), isFalse);
      expect(SongConnectionsCard.isAllowedExternalUrl('http://genius.com/test'), isFalse);
      expect(SongConnectionsCard.isAllowedExternalUrl('javascript:alert(1)'), isFalse);
    });

    test('parseDiscordClientId ignores comments and placeholders', () {
      const sample = '# comment\nYOUR_DISCORD_APPLICATION_ID_HERE\n\n123456789012345678\n';
      expect(PlayerController.parseDiscordClientId(sample), '123456789012345678');
      expect(PlayerController.parseDiscordClientId('# only comment\n'), isEmpty);
      expect(PlayerController.parseDiscordClientId('abc123'), isEmpty);
    });
  });
}
