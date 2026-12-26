import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:path/path.dart' as p;
import 'package:window_manager/window_manager.dart';
import '../domain/player_event.dart';
import '../models/song_info.dart';
import '../models/song_meaning.dart';
import '../services/album_color_service.dart';
import '../services/contracts/platform_webview.dart';
import '../services/discord_service.dart';
import '../services/genius_meaning_service.dart';
import '../services/lyrics_service.dart';
import '../services/media_keys_service.dart';
import '../services/sponsor_block_service.dart';
import '../services/tray_service.dart';
import '../services/ytm_bridge.dart';
import '../views/theme/app_theme.dart';

/// Controlador central de negocio y estado del reproductor.
/// Gestiona la interacción con WebView, Discord RPC, servicio de letras, media keys y system tray.
class PlayerController {
  final PlatformWebView webview = PlatformWebView.create();
  final DiscordService discord = DiscordService();
  final LyricsService lyrics = LyricsService();
  final GeniusMeaningService meaningService = GeniusMeaningService();
  final AlbumColorService albumColorService = AlbumColorService();
  final SponsorBlockService sponsorBlock = SponsorBlockService();
  final MediaKeysService mediaKeys = MediaKeysService();
  late final TrayService tray;

  // Estados reactivos granulares
  final ValueNotifier<bool> isWebviewReady = ValueNotifier<bool>(false);
  final ValueNotifier<SongInfo?> currentSong = ValueNotifier<SongInfo?>(null);
  final ValueNotifier<SongMeaning?> currentMeaning = ValueNotifier<SongMeaning?>(null);
  final ValueNotifier<double> playbackPosition = ValueNotifier<double>(0.0);
  final ValueNotifier<bool> isPlaying = ValueNotifier<bool>(false);
  final ValueNotifier<bool> showKaraoke = ValueNotifier<bool>(false);
  final ValueNotifier<bool> audioOnlyMode = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isLoadingLyrics = ValueNotifier<bool>(false);
  final ValueNotifier<bool> isLoadingMeaning = ValueNotifier<bool>(false);
  final ValueNotifier<bool> discordEnabled = ValueNotifier<bool>(true);
  final ValueNotifier<DiscordStatus> discordStatus = ValueNotifier<DiscordStatus>(DiscordStatus.disabled);
  final ValueNotifier<String> likeStatus = ValueNotifier<String>('INDIFFERENT');
  final ValueNotifier<bool> isShuffle = ValueNotifier<bool>(false);
  final ValueNotifier<String> repeatMode = ValueNotifier<String>('NONE');
  final ValueNotifier<double> volume = ValueNotifier<double>(1.0);
  final ValueNotifier<bool> isMuted = ValueNotifier<bool>(false);
  final ValueNotifier<Color> albumAccent = ValueNotifier<Color>(AppColors.brandRed);
  final ValueNotifier<bool> sponsorBlockEnabled = ValueNotifier<bool>(true);
  final ValueNotifier<int> karaokeTab = ValueNotifier<int>(0); // 0: Letras, 1: Significado
  String _currentTrackUrl = '';
  String _currentCoverUrl = '';
  String _currentVideoId = '';
  List<SkipSegment> _skipSegments = const [];
  double _lastSkippedEnd = -1;
  int _colorReqId = 0;
  int _skipReqId = 0;
  int _lastVolumeSetMs = 0;
  int _lyricsReqId = 0;
  int _meaningReqId = 0;
  Timer? _lyricsDebounce;
  bool _isDisposed = false;

  /// Extrae el primer ID numérico válido (17-20 dígitos) ignorando comentarios `#` y líneas vacías.
  static String parseDiscordClientId(String raw) {
    final numeric = RegExp(r'^\d{17,20}$');
    for (final line in raw.split(RegExp(r'\r?\n'))) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
      if (numeric.hasMatch(trimmed)) return trimmed;
    }
    return '';
  }

  // Callback para errores de inicialización si es necesario
  void Function(String error)? onError;

  PlayerController() {
    tray = TrayService(controller: this);
  }

  Future<void> initialize() async {
    // 1. Cargar Discord Client ID de forma agnóstica (env / dart-define / archivo local)
    String clientId = parseDiscordClientId(DiscordService.defaultClientId);
    if (clientId.isEmpty) {
      clientId = parseDiscordClientId(Platform.environment['DISCORD_CLIENT_ID'] ?? '');
    }
    try {
      final exeDir = p.dirname(Platform.resolvedExecutable);
      final idFile = File(p.join(exeDir, 'discord_client_id.txt'));
      if (idFile.existsSync()) {
        final parsed = parseDiscordClientId(idFile.readAsStringSync());
        if (parsed.isNotEmpty) clientId = parsed;
      }
    } catch (_) {}

    discord.onConnectionChanged = (connected) {
      if (!_isDisposed) {
        discordEnabled.value = connected && discord.isEnabled;
      }
    };
    discord.onStatusChanged = (status) {
      if (!_isDisposed) {
        discordStatus.value = status;
        discordEnabled.value = status == DiscordStatus.connected;
      }
    };
    if (clientId.isNotEmpty) {
      discord.initialize(clientId);
    }
    discordStatus.value = discord.status;
    discordEnabled.value = discord.isConnected && discord.isEnabled;

    // 2. Teclas multimedia globales y System Tray
    mediaKeys.onPlayPause = togglePlayPause;
    mediaKeys.onNextTrack = nextTrack;
    mediaKeys.onPrevTrack = previousTrack;
    mediaKeys.onStop = () => webview.executeScript('document.querySelector("video")?.pause();');
    mediaKeys.initialize();

    await tray.initialize();
    if (_isDisposed) return;

    try {
      await webview.initialize(
        onMessage: _handleWebMessage,
        onError: (err) => onError?.call(err),
      );
      if (_isDisposed) return;
      isWebviewReady.value = true;
    } catch (e) {
      onError?.call('Failed to initialize WebView: $e');
    }
  }

  void _handleWebMessage(dynamic rawMsg) {
    if (_isDisposed) return;
    final event = PlayerEvent.fromDynamic(rawMsg);
    if (event == null) return;

    // Pattern matching exhaustivo de Dart 3
    switch (event) {
      case TrackChangeEvent e:
        final newSong = SongInfo(
          title: e.title,
          artist: e.artist,
          album: e.album,
          coverUrl: e.coverUrl,
          duration: e.duration,
          position: e.position,
          isPlaying: e.isPlaying,
        );

        currentSong.value = newSong;
        playbackPosition.value = e.position;
        isPlaying.value = e.isPlaying;
        likeStatus.value = e.likeStatus;
        isShuffle.value = e.isShuffle;
        repeatMode.value = e.repeatMode;
        _syncVolumeFromEvent(e.volume, e.isMuted);
        _currentTrackUrl = e.trackUrl;
        _updateAlbumAccent(e.coverUrl);
        _updateSponsorBlock(e.trackUrl);
        if (e.isPlaying) {
          discord.updatePresence(
            title: e.title,
            artist: e.artist,
            album: e.album,
            coverUrl: e.coverUrl,
            trackUrl: e.trackUrl,
            position: e.position,
            duration: e.duration,
            isPlaying: true,
          );
        } else {
          discord.clear();
        }

        currentMeaning.value = null;
        tray.updateContextMenu();
        _scheduleLyricsFetch(e.title, e.artist);
        if (showKaraoke.value && karaokeTab.value == 1) {
          fetchMeaning(e.title, e.artist);
        }

      case PlaybackTickEvent e:
        playbackPosition.value = e.position;
        final wasPlaying = isPlaying.value;
        isPlaying.value = e.isPlaying;
        if (likeStatus.value != e.likeStatus) likeStatus.value = e.likeStatus;
        if (isShuffle.value != e.isShuffle) isShuffle.value = e.isShuffle;
        if (repeatMode.value != e.repeatMode) repeatMode.value = e.repeatMode;
        _syncVolumeFromEvent(e.volume, e.isMuted);

        if (e.trackUrl.isNotEmpty) {
          _currentTrackUrl = e.trackUrl;
          _updateSponsorBlock(e.trackUrl);
        }
        if (e.coverUrl.isNotEmpty && e.coverUrl != _currentCoverUrl) {
          _updateAlbumAccent(e.coverUrl);
        }
        if (currentSong.value != null) {
          if (sponsorBlockEnabled.value && e.isPlaying && _skipSegments.isNotEmpty) {
            final seg = SponsorBlockService.findActiveSegment(_skipSegments, e.position);
            if (seg != null && (seg.end - _lastSkippedEnd).abs() > 1.0) {
              _lastSkippedEnd = seg.end;
              seekTo(Duration(milliseconds: (seg.end * 1000).round()));
            }
          }
          final song = currentSong.value!;
          final songWasPlaying = song.isPlaying;
          final prevPos = song.position;
          final durationChanged = e.duration > 0 && (song.duration - e.duration).abs() > 0.5;
          song.position = e.position;
          song.isPlaying = e.isPlaying;
          if (durationChanged) {
            currentSong.value = song.copyWith(duration: e.duration);
          }

          final activeSong = currentSong.value!;
          final posJump = (e.position - prevPos).abs() > 2.5;

          // Update Discord on meaningful state transitions (pause, resume, seek, or corrected duration).
          if (songWasPlaying && !e.isPlaying) {
            discord.updatePresence(
              title: activeSong.title,
              artist: activeSong.artist,
              album: activeSong.album,
              coverUrl: activeSong.coverUrl,
              trackUrl: _currentTrackUrl,
              geniusUrl: currentMeaning.value?.geniusUrl ?? '',
              position: e.position,
              duration: activeSong.duration,
              isPlaying: false,
            );
          } else if (e.isPlaying && (!songWasPlaying || posJump || durationChanged)) {
            discord.updatePresence(
              title: activeSong.title,
              artist: activeSong.artist,
              album: activeSong.album,
              coverUrl: activeSong.coverUrl,
              trackUrl: _currentTrackUrl,
              geniusUrl: currentMeaning.value?.geniusUrl ?? '',
              position: e.position,
              duration: activeSong.duration,
              isPlaying: true,
            );
          }
        }

        if (wasPlaying != e.isPlaying) {
          tray.updateContextMenu();
        }

      case PlayerIdleEvent():
        break;
    }
  }

  void _updateAlbumAccent(String coverUrl) {
    if (coverUrl == _currentCoverUrl || _isDisposed) return;
    _currentCoverUrl = coverUrl;
    final reqId = ++_colorReqId;
    albumColorService.extractAccent(coverUrl).then((color) {
      if (_isDisposed || reqId != _colorReqId) return;
      albumAccent.value = color;
    }).catchError((_) {});
  }

  void _updateSponsorBlock(String trackUrl) {
    final videoId = SponsorBlockService.extractVideoId(trackUrl) ?? '';
    if (videoId == _currentVideoId || _isDisposed) return;
    _currentVideoId = videoId;
    _skipSegments = const [];
    _lastSkippedEnd = -1;
    if (videoId.isEmpty) return;
    final reqId = ++_skipReqId;
    sponsorBlock.getSegments(videoId).then((segments) {
      if (_isDisposed || reqId != _skipReqId) return;
      _skipSegments = segments;
    }).catchError((_) {});
  }

  void _scheduleLyricsFetch(String title, String artist) {
    _lyricsDebounce?.cancel();
    _lyricsDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!_isDisposed) fetchLyrics(title, artist);
    });
  }

  void fetchLyrics(String title, String artist) {
    if (title.isEmpty || _isDisposed) return;
    final reqId = ++_lyricsReqId;
    isLoadingLyrics.value = true;

    lyrics.getLyrics(title, artist).then((res) {
      if (_isDisposed || reqId != _lyricsReqId) return;
      isLoadingLyrics.value = false;
      final song = currentSong.value;
      if (song != null && song.title == title && song.artist == artist) {
        currentSong.value = song.copyWith(
          syncedLyrics: res['synced'] ?? '',
          plainLyrics: res['plain'] ?? '',
        );
      }
    }).catchError((_) {
      if (_isDisposed || reqId != _lyricsReqId) return;
      isLoadingLyrics.value = false;
    });
  }

  void fetchMeaning(String title, String artist) {
    if (title.isEmpty || _isDisposed) return;
    final reqId = ++_meaningReqId;
    isLoadingMeaning.value = true;
    currentMeaning.value = null;

    meaningService.getMeaning(title, artist).then((meaning) {
      if (_isDisposed || reqId != _meaningReqId) return;
      isLoadingMeaning.value = false;
      final song = currentSong.value;
      if (song != null && song.title == title && song.artist == artist) {
        currentMeaning.value = meaning;
        if (isPlaying.value && meaning.geniusUrl.isNotEmpty) {
          discord.updatePresence(
            title: song.title,
            artist: song.artist,
            album: song.album,
            coverUrl: song.coverUrl,
            trackUrl: _currentTrackUrl,
            geniusUrl: meaning.geniusUrl,
            position: playbackPosition.value,
            duration: song.duration,
            isPlaying: true,
            force: true,
          );
        }
      }
    }).catchError((_) {
      if (_isDisposed || reqId != _meaningReqId) return;
      isLoadingMeaning.value = false;
    });
  }

  void togglePlayPause() {
    webview.executeScript(YTMBridge.togglePlayPauseScript);
  }

  void nextTrack() {
    webview.executeScript(YTMBridge.nextTrackScript);
  }

  void previousTrack() {
    webview.executeScript(YTMBridge.previousTrackScript);
  }

  void seekTo(Duration timestamp) {
    final seconds = timestamp.inMilliseconds / 1000.0;
    if (!seconds.isFinite || seconds < 0) return;
    playbackPosition.value = seconds;
    webview.executeScript('(function() { const v = document.querySelector("video"); if (v) v.currentTime = $seconds; })();');
  }

  void toggleAudioOnly() {
    final next = !audioOnlyMode.value;
    audioOnlyMode.value = next;
    webview.executeScript('(${YTMBridge.setVideoVisibleScript})(${!next})');
  }

  void toggleKaraoke() {
    final next = !showKaraoke.value;
    showKaraoke.value = next;
    if (next &&
        currentSong.value != null &&
        currentSong.value!.lyrics.isEmpty &&
        !isLoadingLyrics.value) {
      fetchLyrics(currentSong.value!.title, currentSong.value!.artist);
    }
  }

  void toggleDiscordRpc() {
    // If enabled but waiting on Discord's pipe, retry immediately instead of disabling.
    if (discord.isEnabled && !discord.isConnected) {
      discord.reconnect();
      return;
    }

    final next = !discord.isEnabled;
    discord.setEnabled(next);
    discordStatus.value = discord.status;
    discordEnabled.value = next && discord.isConnected;

    if (next && discord.isConnected && currentSong.value != null) {
      final s = currentSong.value!;
      discord.updatePresence(
        title: s.title,
        artist: s.artist,
        album: s.album,
        coverUrl: s.coverUrl,
        trackUrl: _currentTrackUrl,
        geniusUrl: currentMeaning.value?.geniusUrl ?? '',
        position: playbackPosition.value,
        duration: s.duration,
        isPlaying: isPlaying.value,
      );
    }
  }

  void toggleLike() {
    webview.executeScript(YTMBridge.toggleLikeScript);
  }

  void toggleDislike() {
    webview.executeScript(YTMBridge.toggleDislikeScript);
  }

  void toggleShuffle() {
    webview.executeScript(YTMBridge.toggleShuffleScript);
  }

  void _syncVolumeFromEvent(double nextVolume, bool nextMuted) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - _lastVolumeSetMs < 400) return;
    if ((volume.value - nextVolume).abs() > 0.005) volume.value = nextVolume;
    if (isMuted.value != nextMuted) isMuted.value = nextMuted;
  }

  void setVolume(double value) {
    if (_isDisposed || !value.isFinite) return;
    final clamped = value.clamp(0.0, 1.0);
    _lastVolumeSetMs = DateTime.now().millisecondsSinceEpoch;
    volume.value = clamped;
    if (clamped > 0 && isMuted.value) isMuted.value = false;
    webview.executeScript(YTMBridge.setVolumeScript(clamped));
  }

  void toggleMute() {
    if (_isDisposed) return;
    _lastVolumeSetMs = DateTime.now().millisecondsSinceEpoch;
    isMuted.value = !isMuted.value;
    webview.executeScript(YTMBridge.toggleMuteScript);
  }

  void toggleRepeat() {
    webview.executeScript(YTMBridge.toggleRepeatScript);
  }

  void setKaraokeTab(int index) {
    karaokeTab.value = index;
    if (index == 1 && currentMeaning.value == null && currentSong.value != null) {
      fetchMeaning(currentSong.value!.title, currentSong.value!.artist);
    }
  }

  Future<void> minimizeToTray() async {
    if (!Platform.isWindows) return;
    try {
      await windowManager.hide();
    } catch (_) {}
  }

  Future<void> exitGracefully() async {
    if (_isExiting) return;
    _isExiting = true;
    if (Platform.isWindows) {
      // 0. Persistir tamaño/posición/maximizado antes de ocultar la ventana.
      await tray.saveBoundsNow(force: true).timeout(const Duration(milliseconds: 300), onTimeout: () {});
      // 1. Ocultar la ventana inmediatamente para evitar "Not Responding" visual.
      try {
        await windowManager.hide();
      } catch (_) {}
      // 2. Silenciar y pausar audio/video sin bloquear indefinidamente.
      if (isWebviewReady.value) {
        try {
          await webview
              .executeScript(
                '(function(){document.querySelectorAll("video,audio").forEach(function(el){el.muted=true;el.pause();});})();',
              )
              .timeout(const Duration(milliseconds: 250));
        } catch (_) {}
      }
      // 3. Limpiar presencia de Discord, cerrar pipe IPC y quitar icono de la bandeja.
      await discord.shutdown().timeout(const Duration(milliseconds: 300), onTimeout: () {});
      await tray.dispose().timeout(const Duration(milliseconds: 500), onTimeout: () {});
      // 4. Terminar el proceso inmediatamente para evitar deadlocks COM/Discord_Shutdown en el hilo UI.
      exit(0);
    }
    dispose();
  }

  bool _isExiting = false;

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _lyricsDebounce?.cancel();
    tray.dispose();
    mediaKeys.dispose();
    lyrics.dispose();
    meaningService.dispose();
    sponsorBlock.dispose();
    discord.dispose();
    if (!_isExiting && isWebviewReady.value) {
      try {
        webview.dispose();
      } catch (_) {}
    }
    isWebviewReady.dispose();
    currentSong.dispose();
    currentMeaning.dispose();
    playbackPosition.dispose();
    isPlaying.dispose();
    showKaraoke.dispose();
    audioOnlyMode.dispose();
    isLoadingLyrics.dispose();
    isLoadingMeaning.dispose();
    discordEnabled.dispose();
    discordStatus.dispose();
    likeStatus.dispose();
    isShuffle.dispose();
    repeatMode.dispose();
    volume.dispose();
    isMuted.dispose();
    albumAccent.dispose();
    sponsorBlockEnabled.dispose();
    karaokeTab.dispose();
  }
}
