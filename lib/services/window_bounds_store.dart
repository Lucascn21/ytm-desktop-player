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

  const WindowBounds({
    this.x,
    this.y,
    required this.width,
    required this.height,
  });

  bool get isValid =>
      width.isFinite &&
      height.isFinite &&
      width >= 480 &&
      height >= 360 &&
      (x == null || x!.isFinite) &&
      (y == null || y!.isFinite);

  Map<String, dynamic> toJson() => {
        if (x != null) 'x': x,
        if (y != null) 'y': y,
        'width': width,
        'height': height,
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
      final bounds = WindowBounds(x: x, y: y, width: w.toDouble(), height: h.toDouble());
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

  Future<void> save(Rect rect) async {
    final bounds = WindowBounds(
      x: rect.left,
      y: rect.top,
      width: rect.width,
      height: rect.height,
    );
    if (!bounds.isValid) return;

    try {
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

      payload['window'] = bounds.toJson();
      final tmpFile = File('$filePath.win.tmp');
      await tmpFile.writeAsString(jsonEncode(payload), flush: true);
      await tmpFile.rename(filePath);
    } catch (_) {
      // Never crash the app if disk storage is unavailable.
    }
  }
}
