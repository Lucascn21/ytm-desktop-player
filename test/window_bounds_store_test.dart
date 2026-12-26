import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:ytm_desktop_player/services/window_bounds_store.dart';
import 'package:ytm_desktop_player/services/ytm_bridge.dart';

void main() {
  group('FileWindowBoundsStore', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('ytm_bounds_store_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('round-trips bounds and preserves pill key in ui_state.json', () async {
      final filePath = p.join(tempDir.path, 'ui_state.json');
      await File(filePath).writeAsString('{"pill":{"x":120,"y":12}}');
      final store = FileWindowBoundsStore(filePath);

      await store.save(const Rect.fromLTWH(50, 60, 1440, 900));
      final loaded = await store.load();
      expect(loaded, isNotNull);
      expect(loaded!.x, 50);
      expect(loaded.y, 60);
      expect(loaded.width, 1440);
      expect(loaded.height, 900);

      final raw = await File(filePath).readAsString();
      expect(raw.contains('"pill"'), isTrue);
      expect(raw.contains('"window"'), isTrue);
    });

    test('rejects tiny, corrupt, or non-finite bounds', () async {
      final filePath = p.join(tempDir.path, 'ui_state.json');
      final store = FileWindowBoundsStore(filePath);

      await store.save(const Rect.fromLTWH(0, 0, 200, 100));
      expect(await File(filePath).exists(), isFalse);

      expect(FileWindowBoundsStore.parseJson('{bad'), isNull);
      expect(FileWindowBoundsStore.parseJson('{"window":{"width":"bad","height":720}}'), isNull);
    });
  });

  group('YTMBridge auto-confirm', () {
    test('injectionScript includes ytmusic-you-there-renderer auto-confirm', () {
      expect(YTMBridge.injectionScript.contains('autoConfirmIdlePrompt'), isTrue);
      expect(YTMBridge.injectionScript.contains('ytmusic-you-there-renderer'), isTrue);
    });
  });
}
