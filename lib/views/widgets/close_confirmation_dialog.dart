import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

/// Dark confirmation dialog shown when the user clicks the window close button.
Future<void> showCloseConfirmationDialog({
  required BuildContext context,
  required Future<void> Function() onExit,
}) async {
  final choice = await showDialog<String>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF1A1B22),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
      ),
      title: const Text(
        'Close YTM Desktop Player?',
        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600),
      ),
      content: const Text(
        'Would you like to minimize to the system tray or exit completely?',
        style: TextStyle(color: Colors.white70, fontSize: 14),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop('cancel'),
          style: TextButton.styleFrom(
            foregroundColor: Colors.white70,
          ),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop('tray'),
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            backgroundColor: Colors.white.withValues(alpha: 0.10),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
          child: const Text('Minimize to tray', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFFE50930),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
          onPressed: () => Navigator.of(ctx).pop('exit'),
          child: const Text('Exit', style: TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    ),
  );

  if (choice == 'tray') {
    await windowManager.hide();
  } else if (choice == 'exit') {
    await onExit();
  }
}
