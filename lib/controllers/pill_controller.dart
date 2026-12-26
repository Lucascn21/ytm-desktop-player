import 'package:flutter/material.dart';

import '../services/pill_position_store.dart';

/// Decoupled state holder for dragging, clamping, and persisting the floating pill.
class PillController {
  static const double pillWidth = 320.0;
  static const double pillHeight = 44.0;
  static const double margin = 8.0;

  final PillPositionStore? store;
  final ValueNotifier<Offset?> position = ValueNotifier<Offset?>(null);

  Size? _lastWindowSize;
  bool _userMoved = false;
  bool _dirty = false;
  bool _disposed = false;

  PillController({this.store});

  Offset _defaultOffset(Size windowSize) => Offset(
        (windowSize.width - pillWidth) / 2,
        12.0,
      );

  Offset _clamp(Offset offset, Size windowSize) {
    final maxLeft = (windowSize.width - pillWidth - margin).clamp(margin, double.infinity);
    final maxTop = (windowSize.height - pillHeight - margin).clamp(margin, double.infinity);
    return Offset(
      offset.dx.clamp(margin, maxLeft),
      offset.dy.clamp(margin, maxTop),
    );
  }

  Future<void> load() async {
    final store = this.store;
    if (store == null || _disposed) return;

    final saved = await store.load();
    if (_disposed || _userMoved || saved == null) return;
    if (!saved.dx.isFinite || !saved.dy.isFinite) return;

    final size = _lastWindowSize;
    position.value = size != null ? _clamp(saved, size) : saved;
  }

  void ensureInitialized(Size windowSize) {
    _lastWindowSize = windowSize;
    final current = position.value;
    if (current == null) {
      position.value = _clamp(_defaultOffset(windowSize), windowSize);
      return;
    }
    clampToWindow(windowSize);
  }

  void clampToWindow(Size windowSize) {
    _lastWindowSize = windowSize;
    final current = position.value;
    if (current == null) return;
    final clamped = _clamp(current, windowSize);
    if (clamped != current) {
      position.value = clamped;
    }
  }

  void onPanUpdate(Offset delta, Size windowSize) {
    if (_disposed) return;
    _lastWindowSize = windowSize;
    _userMoved = true;
    _dirty = true;
    final current = position.value ?? _defaultOffset(windowSize);
    position.value = _clamp(current + delta, windowSize);
  }

  Future<void> onPanEnd() async {
    if (_disposed || !_dirty) return;
    _dirty = false;
    final store = this.store;
    final current = position.value;
    if (store == null || current == null) return;
    await store.save(current);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    position.dispose();
  }
}
