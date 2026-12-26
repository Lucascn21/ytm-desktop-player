import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:ytm_desktop_player/services/pill_position_store.dart';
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

    test('preserves normal rect when saving maximized state', () async {
      final filePath = p.join(tempDir.path, 'ui_state.json');
      final store = FileWindowBoundsStore(filePath);

      await store.save(const Rect.fromLTWH(80, 40, 1400, 860));
      await store.saveMaximized();

      final loaded = await store.load();
      expect(loaded, isNotNull);
      expect(loaded!.x, 80);
      expect(loaded.y, 40);
      expect(loaded.width, 1400);
      expect(loaded.height, 860);
      expect(loaded.isMaximized, isTrue);

      await store.save(const Rect.fromLTWH(80, 40, 1400, 860), isMaximized: false);
      final restored = await store.load();
      expect(restored!.isMaximized, isFalse);
    });

    test('saves fallback rect when maximized with no prior bounds', () async {
      final filePath = p.join(tempDir.path, 'ui_state.json');
      final store = FileWindowBoundsStore(filePath);

      await store.saveMaximized();
      final loaded = await store.load();
      expect(loaded, isNotNull);
      expect(loaded!.width, 1280);
      expect(loaded.height, 720);
      expect(loaded.isMaximized, isTrue);
    });

    test('resolveVisibleRect accepts on-screen bounds and rejects disconnected monitor', () {
      const displays = [
        Rect.fromLTWH(0, 0, 1920, 1080),
        Rect.fromLTWH(1920, 0, 1920, 1080),
      ];
      const onSecond = WindowBounds(x: 2000, y: 100, width: 1280, height: 720);
      expect(FileWindowBoundsStore.resolveVisibleRect(onSecond, displays), isNotNull);

      const offScreen = WindowBounds(x: -3000, y: 100, width: 1280, height: 720);
      expect(FileWindowBoundsStore.resolveVisibleRect(offScreen, displays), isNull);

      const singleDisplay = [Rect.fromLTWH(0, 0, 1920, 1080)];
      expect(FileWindowBoundsStore.resolveVisibleRect(onSecond, singleDisplay), isNull);
    });

    test('concurrent pill and window saves preserve both keys', () async {
      final filePath = p.join(tempDir.path, 'ui_state.json');
      final pillStore = FilePillPositionStore(filePath);
      final boundsStore = FileWindowBoundsStore(filePath);

      await Future.wait([
        pillStore.save(const Offset(420, 16)),
        boundsStore.save(const Rect.fromLTWH(100, 80, 1366, 768)),
        pillStore.save(const Offset(500, 20)),
      ]);

      final pill = await pillStore.load();
      final win = await boundsStore.load();
      expect(pill, const Offset(500, 20));
      expect(win, isNotNull);
      expect(win!.width, 1366);
      expect(win.height, 768);
    });
  });

  group('YTMBridge auto-confirm', () {
    test('injectionScript includes ytmusic-you-there-renderer auto-confirm', () {
      expect(YTMBridge.injectionScript.contains('autoConfirmIdlePrompt'), isTrue);
      expect(YTMBridge.injectionScript.contains('ytmusic-you-there-renderer'), isTrue);
    });
  });
}
