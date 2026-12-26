import 'package:flutter/material.dart';
import '../../controllers/player_controller.dart';
import '../../models/song_info.dart';
import '../theme/app_theme.dart';

/// Lista reactiva de letras sincronizadas con desplazamiento automático suave.
class KaraokeLyricsList extends StatefulWidget {
  final PlayerController controller;
  final SongInfo song;

  const KaraokeLyricsList({
    super.key,
    required this.controller,
    required this.song,
  });

  @override
  State<KaraokeLyricsList> createState() => _KaraokeLyricsListState();
}

class _KaraokeLyricsListState extends State<KaraokeLyricsList> {
  final ScrollController _scrollController = ScrollController();
  int _lastActiveIndex = -1;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _checkScrollToActive(int activeIdx) {
    if (activeIdx != _lastActiveIndex && activeIdx >= 0) {
      _lastActiveIndex = activeIdx;
      if (_scrollController.hasClients) {
        final target = activeIdx * 60.0 - 160.0;
        _scrollController.animateTo(
          target > 0 ? target : 0,
          duration: AppMotion.emphasized,
          curve: AppMotion.spatialCurve,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final song = widget.song;

    if (song.lyrics.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              song.plainLyrics.isNotEmpty ? song.plainLyrics : 'Lyrics are not available for this track.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.white.withValues(alpha: AppColors.textSecondaryAlpha),
                height: 1.75,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white70,
                side: BorderSide(color: Colors.white.withValues(alpha: 0.2)),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Retry search', style: TextStyle(fontSize: 12)),
              onPressed: () => widget.controller.fetchLyrics(song.title, song.artist),
            ),
          ],
        ),
      );
    }

    return RepaintBoundary(
      child: ValueListenableBuilder<double>(
        valueListenable: widget.controller.playbackPosition,
        builder: (context, position, _) {
          final activeIdx = song.currentLyricIndex;
          if (activeIdx != _lastActiveIndex && activeIdx >= 0) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _checkScrollToActive(activeIdx);
            });
          }

          return ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(vertical: 140),
            itemCount: song.lyrics.length,
            itemBuilder: (context, i) {
              final isActive = (i == activeIdx);
              return InkWell(
                onTap: () => widget.controller.seekTo(song.lyrics[i].timestamp),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  child: AnimatedDefaultTextStyle(
                    duration: AppMotion.standard,
                    curve: AppMotion.spatialCurve,
                    style: TextStyle(
                      fontSize: isActive ? 26 : 18,
                      fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                      color: isActive
                          ? Colors.white
                          : Colors.white.withValues(alpha: AppColors.lyricInactiveAlpha),
                      height: 1.4,
                    ),
                    child: Text(song.lyrics[i].text),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
