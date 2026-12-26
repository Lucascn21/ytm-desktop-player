import 'package:flutter/material.dart';
import '../../controllers/player_controller.dart';
import '../../services/discord_service.dart';
import '../theme/app_theme.dart';

/// Compact Discord RPC status button with distinct visual feedback for
/// connected, connecting, waiting/retrying, and disabled states.
class DiscordStatusButton extends StatelessWidget {
  final PlayerController controller;

  const DiscordStatusButton({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<DiscordStatus>(
      valueListenable: controller.discordStatus,
      builder: (context, status, _) {
        final (tooltip, iconColor, indicator) = switch (status) {
          DiscordStatus.connected => (
              'Discord RPC: Connected (click to disable)',
              AppColors.discordBlurple,
              _statusDot(AppColors.discordOnline),
            ),
          DiscordStatus.connecting => (
              'Discord RPC: Connecting…',
              AppColors.discordBlurple.withValues(alpha: 0.72),
              const SizedBox(
                width: 8,
                height: 8,
                child: CircularProgressIndicator(
                  strokeWidth: 1.5,
                  color: AppColors.discordBlurple,
                ),
              ),
            ),
          DiscordStatus.waiting => (
              'Discord not detected — retrying (click to retry)',
              Colors.white.withValues(alpha: AppColors.iconInactiveAlpha),
              _statusDot(AppColors.discordIdle),
            ),
          DiscordStatus.disabled => (
              'Discord RPC: Disabled (click to enable)',
              Colors.white.withValues(alpha: AppColors.iconInactiveAlpha),
              _statusDot(Colors.white.withValues(alpha: AppColors.iconSubtleAlpha)),
            ),
        };

        return Semantics(
          button: true,
          label: tooltip,
          child: InkWell(
            onTap: controller.toggleDiscordRpc,
            borderRadius: BorderRadius.circular(20),
            child: Tooltip(
              message: tooltip,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.discord_rounded, size: 16, color: iconColor),
                    const SizedBox(width: 5),
                    SizedBox(
                      width: 8,
                      height: 8,
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: AppMotion.fast,
                          switchInCurve: AppMotion.effectsCurve,
                          switchOutCurve: AppMotion.effectsCurve,
                          child: KeyedSubtree(key: ValueKey(status), child: indicator),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static Widget _statusDot(Color color) {
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}
