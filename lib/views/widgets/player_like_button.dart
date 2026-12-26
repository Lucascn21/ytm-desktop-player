import 'package:flutter/material.dart';
import '../../controllers/player_controller.dart';
import '../theme/app_theme.dart';

/// Botón interactivo de Like/Dislike de YouTube Music.
class PlayerLikeButton extends StatelessWidget {
  final PlayerController controller;

  const PlayerLikeButton({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: controller.likeStatus,
      builder: (context, status, _) {
        final isLiked = status == 'LIKE';
        return Tooltip(
          message: isLiked ? 'Remove like' : 'Like',
          child: InkWell(
            onTap: controller.toggleLike,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(
                isLiked ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined,
                color: isLiked
                    ? AppColors.brandRed
                    : Colors.white.withValues(alpha: AppColors.iconInactiveAlpha),
                size: 16,
              ),
            ),
          ),
        );
      },
    );
  }
}
