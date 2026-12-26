import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:path/path.dart' as p;

import 'window_bounds_store.dart';

/// Abstraction for persisting the floating pill position across sessions.
abstract interface class PillPositionStore {
  Future<Offset?> load();
  Future<void> save(Offset position);
}

/// JSON file-backed implementation storing coordinates under `%LOCALAPPDATA%`.
class FilePillPositionStore implements PillPositionStore {
  static const String _appFolder = 'YTMDesktopPlayer';
  static const String _fileName = 'ui_state.json';

  final String filePath;

  const FilePillPositionStore(this.filePath);

  /// Resolves a writable per-user location, falling back next to the executable.
  factory FilePillPositionStore.defaultLocation() {
    final localAppData = Platform.environment['LOCALAPPDATA'];
    final baseDir = (localAppData != null && localAppData.trim().isNotEmpty)
        ? p.join(localAppData, _appFolder)
        : p.dirname(Platform.resolvedExecutable);
    return FilePillPositionStore(p.join(baseDir, _fileName));
  }

  static Offset? parseJson(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;
    final pill = decoded['pill'];
    if (pill is! Map<String, dynamic>) return null;
    final x = pill['x'];
    final y = pill['y'];
    if (x is! num || y is! num) return null;
    final dx = x.toDouble();
    final dy = y.toDouble();
    if (!dx.isFinite || !dy.isFinite) return null;
    return Offset(dx, dy);
  }

  @override
  Future<Offset?> load() async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return null;
      final raw = await file.readAsString();
      return parseJson(raw);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(Offset position) async {
    if (!position.dx.isFinite || !position.dy.isFinite) return;
    try {
      await FileWindowBoundsStore.writeJsonKey(
        filePath,
        'pill',
        {'x': position.dx, 'y': position.dy},
      );
    } catch (_) {
      // Never crash the player if disk storage is unavailable or read-only.
    }
  }
}
