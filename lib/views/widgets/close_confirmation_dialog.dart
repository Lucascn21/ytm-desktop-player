import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';
import '../theme/app_theme.dart';

/// Dark confirmation dialog shown when the user clicks the window close button.
Future<void> showCloseConfirmationDialog({
  required BuildContext context,
  required Future<void> Function() onExit,
}) async {
  final choice = await showDialog<String>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.surfaceDialog,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.white.withValues(alpha: 0.12)),
      ),
      title: const Text(
        'Close YTM Desktop Player?',
        style: TextStyle(color: Colors.white, fontSize: 16, height: 24 / 16, fontWeight: FontWeight.w600),
      ),
      content: Text(
        'Would you like to minimize to the system tray or exit completely?',
        style: TextStyle(color: Colors.white.withValues(alpha: AppColors.textSecondaryAlpha), fontSize: 14, height: 20 / 14),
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
            backgroundColor: AppColors.brandRed,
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
