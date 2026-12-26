import 'package:flutter/material.dart';
import '../../controllers/player_controller.dart';
import '../theme/app_theme.dart';

/// Selector contextual integrado en la píldora flotante para alternar entre Web, Letras e Historia.
class PillContextualTabs extends StatelessWidget {
  final PlayerController controller;

  const PillContextualTabs({super.key, required this.controller});

  Widget _buildTabButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      selected: isSelected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.effectsCurve,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white.withValues(alpha: 0.16) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: isSelected ? Colors.white : Colors.white.withValues(alpha: AppColors.textSecondaryAlpha),
              ),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  height: 16 / 11,
                  letterSpacing: 0.5,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? Colors.white : Colors.white.withValues(alpha: AppColors.textSecondaryAlpha),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: controller.showKaraoke,
      builder: (context, showKaraoke, _) {
        if (!showKaraoke) {
          return InkWell(
            onTap: controller.toggleKaraoke,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withValues(alpha: 0.24)),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lyrics_rounded, size: 14, color: Colors.white),
                  SizedBox(width: 6),
                  Text(
                    'Lyrics',
                    style: TextStyle(
                      fontSize: 11,
                      height: 16 / 11,
                      letterSpacing: 0.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: controller.toggleKaraoke,
              borderRadius: BorderRadius.circular(16),
              child: Tooltip(
                message: 'Back to YouTube Music Web',
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.open_in_browser_rounded, size: 14, color: Colors.white70),
                      SizedBox(width: 5),
                      Text(
                        'Web',
                        style: TextStyle(
                          fontSize: 11,
                          height: 16 / 11,
                          letterSpacing: 0.5,
                          fontWeight: FontWeight.w500,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Container(width: 1, height: 14, margin: const EdgeInsets.symmetric(horizontal: 6), color: Colors.white12),
            ValueListenableBuilder<int>(
              valueListenable: controller.karaokeTab,
              builder: (context, activeTab, _) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildTabButton(
                      label: 'Lyrics',
                      icon: Icons.lyrics_rounded,
                      isSelected: activeTab == 0,
                      onTap: () => controller.setKaraokeTab(0),
                    ),
                    const SizedBox(width: 2),
                    _buildTabButton(
                      label: 'Story',
                      icon: Icons.auto_stories_rounded,
                      isSelected: activeTab == 1,
                      onTap: () => controller.setKaraokeTab(1),
                    ),
                  ],
                );
              },
            ),
          ],
        );
      },
    );
  }
}
