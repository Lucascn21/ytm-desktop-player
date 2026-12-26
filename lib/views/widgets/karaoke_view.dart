import 'package:flutter/material.dart';
import '../../controllers/player_controller.dart';
import '../../models/song_info.dart';
import '../theme/app_theme.dart';
import 'bottom_player_bar.dart';
import 'karaoke_cover_panel.dart';
import 'karaoke_lyrics_list.dart';
import 'song_meaning_view.dart';

/// Vista de pantalla completa para letras sincronizadas (Karaoke), significado e historia y carátula HD.
class KaraokeView extends StatelessWidget {
  final PlayerController controller;
  final SongInfo song;

  const KaraokeView({
    super.key,
    required this.controller,
    required this.song,
  });

  Widget _buildContent(int activeTab) {
    return activeTab == 1
        ? SongMeaningView(controller: controller, song: song)
        : KaraokeLyricsList(controller: controller, song: song);
  }

  Widget _buildMobileLayout(int activeTab) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 50, 16, 8),
      child: _buildContent(activeTab),
    );
  }

  Widget _buildDesktopLayout(int activeTab) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 60, 40, 10),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: KaraokeCoverPanel(controller: controller, song: song),
          ),
          Container(
            width: 1,
            margin: const EdgeInsets.symmetric(horizontal: 32),
            color: Colors.white.withValues(alpha: 0.06),
          ),
          Expanded(
            flex: 6,
            child: _buildContent(activeTab),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Color>(
      valueListenable: controller.albumAccent,
      builder: (context, accent, child) {
        final topGlow = Color.lerp(const Color(0xFF0F1015), accent, 0.16) ?? const Color(0xFF1E1015);
        return AnimatedContainer(
          duration: AppMotion.emphasized,
          curve: AppMotion.effectsCurve,
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(-0.5, -0.3),
              radius: 1.3,
              colors: [
                topGlow,
                const Color(0xFF0F1015),
                const Color(0xFF0A0B0E),
              ],
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
          child: child,
        );
      },
      child: Column(
        children: [
          Expanded(
            child: ValueListenableBuilder<int>(
              valueListenable: controller.karaokeTab,
              builder: (context, activeTab, _) {
                return LayoutBuilder(
                  builder: (context, constraints) {
                    return constraints.maxWidth < 650
                        ? _buildMobileLayout(activeTab)
                        : _buildDesktopLayout(activeTab);
                  },
                );
              },
            ),
          ),
          BottomPlayerBar(controller: controller, song: song),
        ],
      ),
    );
  }
}
