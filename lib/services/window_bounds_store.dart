import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:path/path.dart' as p;

/// Window geometry saved across sessions in `ui_state.json`.
class WindowBounds {
  final double? x;
  final double? y;
  final double width;
  final double height;
  final bool isMaximized;

  const WindowBounds({
    this.x,
    this.y,
    required this.width,
    required this.height,
    this.isMaximized = false,
  });

  bool get isValid =>
      width.isFinite &&
      height.isFinite &&
      width >= 480 &&
      height >= 360 &&
      (x == null || x!.isFinite) &&
      (y == null || y!.isFinite);

  WindowBounds copyWith({
    double? x,
    double? y,
    double? width,
    double? height,
    bool? isMaximized,
  }) {
    return WindowBounds(
      x: x ?? this.x,
      y: y ?? this.y,
      width: width ?? this.width,
      height: height ?? this.height,
      isMaximized: isMaximized ?? this.isMaximized,
    );
  }

  Map<String, dynamic> toJson() => {
        if (x != null) 'x': x,
        if (y != null) 'y': y,
        'width': width,
        'height': height,
        if (isMaximized) 'maximized': true,
      };
}

/// Persists window size and position alongside the pill coordinates in `%LOCALAPPDATA%\YTMDesktopPlayer\ui_state.json`.
class FileWindowBoundsStore {
  static const String _appFolder = 'YTMDesktopPlayer';
  static const String _fileName = 'ui_state.json';

  final String filePath;

  const FileWindowBoundsStore(this.filePath);

  factory FileWindowBoundsStore.defaultLocation() {
    final localAppData = Platform.environment['LOCALAPPDATA'];
    final baseDir = (localAppData != null && localAppData.trim().isNotEmpty)
        ? p.join(localAppData, _appFolder)
        : p.dirname(Platform.resolvedExecutable);
    return FileWindowBoundsStore(p.join(baseDir, _fileName));
  }

  static WindowBounds? parseJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final win = decoded['window'];
      if (win is! Map<String, dynamic>) return null;
      final w = win['width'];
      final h = win['height'];
      if (w is! num || h is! num) return null;
      final x = win['x'] is num ? (win['x'] as num).toDouble() : null;
      final y = win['y'] is num ? (win['y'] as num).toDouble() : null;
      final isMaximized = win['maximized'] == true;
      final bounds = WindowBounds(
        x: x,
        y: y,
        width: w.toDouble(),
        height: h.toDouble(),
        isMaximized: isMaximized,
      );
      return bounds.isValid ? bounds : null;
    } catch (_) {
      return null;
    }
  }

  Future<WindowBounds?> load() async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return null;
      return parseJson(await file.readAsString());
    } catch (_) {
      return null;
    }
  }

  Future<void> save(Rect rect, {bool isMaximized = false}) async {
    final bounds = WindowBounds(
      x: rect.left,
      y: rect.top,
      width: rect.width,
      height: rect.height,
      isMaximized: isMaximized,
    );
    if (!bounds.isValid) return;
    await saveBounds(bounds);
  }

  /// Updates only the `maximized` flag while keeping the last saved normal rect.
  Future<void> saveMaximized({bool fallbackIfMissing = true}) async {
    final existing = await load();
    if (existing != null) {
      await saveBounds(existing.copyWith(isMaximized: true));
    } else if (fallbackIfMissing) {
      await saveBounds(
        const WindowBounds(width: 1280, height: 720, isMaximized: true),
      );
    }
  }

  /// Serialized per-file write queues preventing concurrent read-modify-write races.
  static final Map<String, Future<void>> _writeQueues = {};
  static int _tmpCounter = 0;

  /// Runs [action] strictly after any pending write to the same [filePath].
  static Future<void> runSerialized(String filePath, Future<void> Function() action) {
    final key = p.normalize(filePath).toLowerCase();
    final previous = _writeQueues[key] ?? Future<void>.value();
    final next = previous.catchError((_) {}).then((_) => action());
    _writeQueues[key] = next;
    return next;
  }

  /// Atomically updates a single top-level [jsonKey] in `ui_state.json`.
  static Future<void> writeJsonKey(String filePath, String jsonKey, Object value) {
    return runSerialized(filePath, () async {
      final file = File(filePath);
      await file.parent.create(recursive: true);

      Map<String, dynamic> payload = {};
      if (await file.exists()) {
        try {
          final decoded = jsonDecode(await file.readAsString());
          if (decoded is Map<String, dynamic>) {
            payload = Map<String, dynamic>.from(decoded);
          }
        } catch (_) {}
      }

      payload[jsonKey] = value;
      final stamp = '${DateTime.now().microsecondsSinceEpoch}_${_tmpCounter++}';
      final tmpFile = File('$filePath.$stamp.tmp');
      await tmpFile.writeAsString(jsonEncode(payload), flush: true);
      await tmpFile.rename(filePath);
    });
  }

  /// Returns a [Rect] if [bounds] has a reachable region on any display in [displayRects],
  /// or `null` if the saved coordinates are off-screen (e.g. disconnected monitor).
  static Rect? resolveVisibleRect(WindowBounds bounds, List<Rect> displayRects) {
    if (bounds.x == null || bounds.y == null) return null;
    final candidate = Rect.fromLTWH(bounds.x!, bounds.y!, bounds.width, bounds.height);
    if (displayRects.isEmpty) return candidate;
    for (final display in displayRects) {
      final overlap = candidate.intersect(display);
      if (overlap.width >= 100 && overlap.height >= 80) {
        return candidate;
      }
    }
    return null;
  }

  Future<void> saveBounds(WindowBounds bounds) async {
    if (!bounds.isValid) return;

    try {
      await writeJsonKey(filePath, 'window', bounds.toJson());
    } catch (_) {
      // Never crash the app if disk storage is unavailable.
    }
  }
}
