import 'package:flutter/material.dart';
import '../../controllers/player_controller.dart';
import '../theme/app_theme.dart';
import 'pill_contextual_tabs.dart';

/// Píldora flotante dinámica y unificada con glassmorphism.
/// Centraliza Discord RPC, Ahorro GPU y el selector contextual de vistas (Reproductor / Letras / Historia).
class FloatingIslandPill extends StatelessWidget {
  final PlayerController controller;

  const FloatingIslandPill({super.key, required this.controller});

  Widget _buildDiscordButton() {
    return ValueListenableBuilder<bool>(
      valueListenable: controller.discordEnabled,
      builder: (context, isEnabled, _) => InkWell(
        onTap: controller.toggleDiscordRpc,
        borderRadius: BorderRadius.circular(20),
        child: Tooltip(
          message: isEnabled ? 'Discord RPC Active' : 'Discord RPC Disabled',
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            child: Row(
              children: [
                Icon(
                  Icons.discord_rounded,
                  size: 16,
                  color: isEnabled
                      ? AppColors.discordBlurple
                      : Colors.white.withValues(alpha: AppColors.iconInactiveAlpha),
                ),
                const SizedBox(width: 5),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isEnabled
                        ? AppColors.discordOnline
                        : Colors.white.withValues(alpha: AppColors.iconSubtleAlpha),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEcoModeButton() {
    return ValueListenableBuilder<bool>(
      valueListenable: controller.audioOnlyMode,
      builder: (context, audioOnly, _) => InkWell(
        onTap: controller.toggleAudioOnly,
        borderRadius: BorderRadius.circular(20),
        child: Tooltip(
          message: audioOnly ? 'GPU Mode: Power saving' : 'GPU Mode: Standard',
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            child: Icon(
              audioOnly ? Icons.energy_savings_leaf_rounded : Icons.energy_savings_leaf_outlined,
              size: 16,
              color: audioOnly
                  ? Colors.greenAccent
                  : Colors.white.withValues(alpha: AppColors.iconInactiveAlpha),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceBar.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.55),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: Tooltip(
              message: 'Drag to move',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                child: Icon(
                  Icons.drag_indicator_rounded,
                  size: 14,
                  color: Colors.white.withValues(alpha: AppColors.iconSubtleAlpha),
                ),
              ),
            ),
          ),
          _buildDiscordButton(),
          Container(width: 1, height: 14, margin: const EdgeInsets.symmetric(horizontal: 4), color: Colors.white12),
          _buildEcoModeButton(),
          Container(width: 1, height: 14, margin: const EdgeInsets.symmetric(horizontal: 6), color: Colors.white12),
          PillContextualTabs(controller: controller),
        ],
      ),
    );
  }
}
