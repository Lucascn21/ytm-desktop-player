import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ytm_desktop_player/services/discord_ipc_client.dart';
import 'package:ytm_desktop_player/services/discord_service.dart';

void main() {
  group('DiscordIpcClient framing', () {
    test('encodes little-endian opcode, length, and UTF-8 JSON payload', () {
      final packet = DiscordIpcClient.encodePacket(
        DiscordIpcClient.opcodeHandshake,
        {'v': 1, 'client_id': '123456789012345678'},
      );

      final header = ByteData.sublistView(packet, 0, 8);
      expect(header.getUint32(0, Endian.little), DiscordIpcClient.opcodeHandshake);

      final length = header.getUint32(4, Endian.little);
      final body = packet.sublist(8);
      expect(body.length, length);

      final decoded = jsonDecode(utf8.decode(body)) as Map<String, dynamic>;
      expect(decoded['v'], 1);
      expect(decoded['client_id'], '123456789012345678');
    });
  });

  group('DiscordService.buildListeningActivity', () {
    test('builds modern LISTENING activity with status_display_type and progress bar timestamps', () {
      final activity = DiscordService.buildListeningActivity(
        title: 'Midnight City',
        artist: 'M83',
        album: 'Hurry Up',
        coverUrl: 'https://lh3.googleusercontent.com/cover.jpg',
        startEpoch: 1700000000,
        endEpoch: 1700000244,
      );

      expect(activity['type'], 2);
      expect(activity['status_display_type'], 2);
      expect(activity['details'], 'Midnight City');
      expect(activity['state'], 'M83');
      expect(activity['timestamps'], {'start': 1700000000, 'end': 1700000244});
      expect(
        activity['assets'],
        {'large_text': 'Hurry Up', 'large_image': 'https://lh3.googleusercontent.com/cover.jpg'},
      );
    });

    test('pads 1-char title and omits invalid cover URL or missing end timestamp', () {
      final activity = DiscordService.buildListeningActivity(
        title: 'X',
        artist: '',
        album: '',
        coverUrl: 'http://insecure.example/cover.png',
        startEpoch: 1700000000,
        endEpoch: 0,
      );

      expect(activity['details'], 'X ');
      expect(activity['state'], 'YouTube Music');
      expect(activity['timestamps'], {'start': 1700000000});
      expect((activity['assets'] as Map).containsKey('large_image'), isFalse);
      expect((activity['assets'] as Map)['large_text'], 'YouTube Music');
      expect(activity.containsKey('buttons'), isFalse);
    });

    test('adds Listen on YouTube Music button, links, and optional Song Story button', () {
      final activity = DiscordService.buildListeningActivity(
        title: 'Zzz',
        artist: 'EDEN',
        album: 'Zzz',
        coverUrl: 'https://lh3.googleusercontent.com/cover.jpg',
        trackUrl: 'https://music.youtube.com/watch?v=dQw4w9WgXcQ',
        artistUrl: 'https://music.youtube.com/channel/UC123456',
        geniusUrl: 'https://genius.com/Eden-zzz-lyrics',
        startEpoch: 1700000000,
        endEpoch: 1700000181,
      );

      expect(activity['details_url'], 'https://music.youtube.com/watch?v=dQw4w9WgXcQ');
      expect(activity['state_url'], 'https://music.youtube.com/channel/UC123456');
      expect((activity['assets'] as Map)['large_url'], 'https://music.youtube.com/watch?v=dQw4w9WgXcQ');
      expect((activity['assets'] as Map)['large_text'], 'YouTube Music');
      expect(activity['buttons'], [
        {'label': 'Listen on YouTube Music', 'url': 'https://music.youtube.com/watch?v=dQw4w9WgXcQ'},
        {'label': 'Song Story', 'url': 'https://genius.com/Eden-zzz-lyrics'},
      ]);
      expect(DiscordService.isValidYtmTrackUrl('https://evil.com/watch?v=dQw4w9WgXcQ'), isFalse);
      expect(DiscordService.isValidGeniusUrl('https://user:pass@genius.com/test'), isFalse);
    });
  });
}
