import 'package:flutter/material.dart';

/// Controlador desacoplado para la posición y arrastre de la píldora flotante.
class PillController {
  static const double pillWidth = 320.0;
  static const double pillHeight = 44.0;
  static const double margin = 8.0;

  final ValueNotifier<Offset?> position = ValueNotifier<Offset?>(null);

  void ensureInitialized(Size windowSize) {
    if (position.value == null) {
      position.value = Offset(
        (windowSize.width - pillWidth) / 2,
        12.0,
      );
    }
  }

  void onPanUpdate(Offset delta, Size windowSize) {
    final current = position.value ?? Offset((windowSize.width - pillWidth) / 2, 12.0);
    final maxLeft = (windowSize.width - pillWidth - margin).clamp(margin, double.infinity);
    final maxTop = (windowSize.height - pillHeight - margin).clamp(margin, double.infinity);

    final newX = (current.dx + delta.dx).clamp(margin, maxLeft);
    final newY = (current.dy + delta.dy).clamp(margin, maxTop);

    position.value = Offset(newX, newY);
  }

  void dispose() {
    position.dispose();
  }
}
