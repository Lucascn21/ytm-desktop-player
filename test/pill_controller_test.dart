import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:ytm_desktop_player/controllers/pill_controller.dart';
import 'package:ytm_desktop_player/services/pill_position_store.dart';

class _FakePillStore implements PillPositionStore {
  Offset? stored;
  int saveCount = 0;
  bool throwOnLoad = false;
  Completer<Offset?>? loadCompleter;

  @override
  Future<Offset?> load() {
    if (throwOnLoad) return Future.error(Exception('disk error'));
    if (loadCompleter != null) return loadCompleter!.future;
    return Future.value(stored);
  }

  @override
  Future<void> save(Offset position) async {
    saveCount++;
    stored = position;
  }
}

void main() {
  group('PillController persistence & regression tests', () {
    const windowSize = Size(1000, 800);

    test('loads saved position and clamps it inside current window bounds', () async {
      final store = _FakePillStore()..stored = const Offset(1600, 950);
      final pill = PillController(store: store);

      pill.ensureInitialized(windowSize);
      await pill.load();

      expect(
        pill.position.value,
        Offset(
          windowSize.width - PillController.pillWidth - PillController.margin,
          windowSize.height - PillController.pillHeight - PillController.margin,
        ),
      );
      pill.dispose();
    });

    test('saves only on onPanEnd, not on every onPanUpdate tick', () async {
      final store = _FakePillStore();
      final pill = PillController(store: store);

      pill.ensureInitialized(windowSize);
      pill.onPanUpdate(const Offset(40, 25), windowSize);
      pill.onPanUpdate(const Offset(10, 15), windowSize);
      expect(store.saveCount, 0);

      await pill.onPanEnd();
      expect(store.saveCount, 1);
      expect(store.stored, pill.position.value);

      // Calling onPanEnd again without dragging does not trigger a redundant write.
      await pill.onPanEnd();
      expect(store.saveCount, 1);
      pill.dispose();
    });

    test('delayed load does not overwrite a user drag', () async {
      final completer = Completer<Offset?>();
      final store = _FakePillStore()..loadCompleter = completer;
      final pill = PillController(store: store);

      pill.ensureInitialized(windowSize);
      final loadFuture = pill.load();

      pill.onPanUpdate(const Offset(100, 50), windowSize);
      final afterDrag = pill.position.value;

      completer.complete(const Offset(12, 12));
      await loadFuture;

      expect(pill.position.value, afterDrag);
      pill.dispose();
    });

    test('ignores non-finite or missing saved values and keeps default', () async {
      final store = _FakePillStore()..stored = const Offset(double.nan, 20);
      final pill = PillController(store: store);

      pill.ensureInitialized(windowSize);
      final initial = pill.position.value;
      await pill.load();

      expect(pill.position.value, initial);
      pill.dispose();
    });

    test('clamps position when window shrinks without notifying if unchanged', () {
      final pill = PillController();
      pill.ensureInitialized(const Size(1200, 800));
      pill.onPanUpdate(const Offset(450, 500), const Size(1200, 800));

      var notifications = 0;
      pill.position.addListener(() => notifications++);

      // Same size -> no notification.
      pill.clampToWindow(const Size(1200, 800));
      expect(notifications, 0);

      // Smaller window -> clamped back into view.
      pill.clampToWindow(const Size(600, 400));
      expect(notifications, 1);
      expect(pill.position.value!.dx, 600 - PillController.pillWidth - PillController.margin);
      expect(pill.position.value!.dy, 400 - PillController.pillHeight - PillController.margin);
      pill.dispose();
    });

    test('handles load completing after dispose without throwing', () async {
      final completer = Completer<Offset?>();
      final store = _FakePillStore()..loadCompleter = completer;
      final pill = PillController(store: store);

      final loadFuture = pill.load();
      pill.dispose();
      completer.complete(const Offset(50, 50));
      await loadFuture;
      await pill.onPanEnd();
    });
  });

  group('FilePillPositionStore', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('ytm_pill_store_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('round-trips coordinates and preserves other keys in JSON', () async {
      final filePath = p.join(tempDir.path, 'nested', 'ui_state.json');
      await Directory(p.dirname(filePath)).create(recursive: true);
      await File(filePath).writeAsString('{"window":{"width":1280}}');
      final store = FilePillPositionStore(filePath);

      await store.save(const Offset(123.5, 45.25));
      expect(await store.load(), const Offset(123.5, 45.25));

      final raw = await File(filePath).readAsString();
      expect(raw.contains('"window"'), isTrue);
      expect(raw.contains('"pill"'), isTrue);
    });

    test('returns null for corrupt or invalid JSON', () async {
      final filePath = p.join(tempDir.path, 'ui_state.json');
      await File(filePath).writeAsString('{not-json');
      final store = FilePillPositionStore(filePath);

      expect(await store.load(), isNull);
      expect(FilePillPositionStore.parseJson('{"pill":{"x":"bad","y":10}}'), isNull);
      expect(FilePillPositionStore.parseJson('{"pill":{"x":10}}'), isNull);
      expect(FilePillPositionStore.parseJson('{}'), isNull);
    });

    test('ignores non-finite coordinates on save', () async {
      final filePath = p.join(tempDir.path, 'ui_state.json');
      final store = FilePillPositionStore(filePath);

      await store.save(const Offset(double.infinity, 10));
      expect(await File(filePath).exists(), isFalse);
    });
  });
}
