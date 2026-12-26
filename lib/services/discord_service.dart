import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'discord_ipc_client.dart';
import 'track_utils.dart';

/// High-level Discord RPC connection state for accurate UI feedback.
enum DiscordStatus { disabled, connecting, waiting, connected }

/// Pure-Dart Discord Rich Presence service speaking local IPC (`discord-ipc-0..9`).
/// Supports `LISTENING` (type 2), `status_display_type`, and real progress bar timestamps (`start` + `end`).
class DiscordService {
  static const String defaultClientId = String.fromEnvironment('DISCORD_CLIENT_ID', defaultValue: '');

  final DiscordIpcClient _ipc;
  void Function(bool connected)? onConnectionChanged;
  void Function(DiscordStatus status)? onStatusChanged;
  String _clientId = '';
  bool isConnected = false;
  bool isEnabled = true;
  DiscordStatus status = DiscordStatus.disabled;

  String _currentTrackId = '';
  int _currentStartEpoch = 0;
  int _currentEndEpoch = 0;
  double _lastKnownPosition = 0;
  Timer? _clearDebounce;
  Timer? _retryTimer;
  int _retryAttempt = 0;
  bool _isDisposed = false;
  Future<void> _queue = Future<void>.value();

  DiscordService({DiscordIpcClient? ipc}) : _ipc = ipc ?? DiscordIpcClient();

  /// Safely truncates [input] to at most [maxBytes] UTF-8 bytes without splitting runes.
  static String truncateUtf8(String input, int maxBytes) {
    final bytes = utf8.encode(input);
    if (bytes.length <= maxBytes) return input;
    var end = maxBytes;
    while (end > 0 && (bytes[end] & 0xC0) == 0x80) {
      end--;
    }
    return utf8.decode(bytes.sublist(0, end), allowMalformed: false);
  }

  /// Ensures non-empty strings satisfy Discord's 2-character minimum for `details`/`state`.
  static String _normalizeActivityText(String raw, int maxBytes) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final padded = trimmed.length < 2 ? '$trimmed ' : trimmed;
    return truncateUtf8(padded, maxBytes);
  }

  /// Validates a YouTube Music watch URL for the optional Discord action button.
  static bool isValidYtmTrackUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.scheme != 'https' || uri.host != 'music.youtube.com') return false;
    final v = uri.queryParameters['v'] ?? '';
    return uri.path == '/watch' && RegExp(r'^[A-Za-z0-9_-]{11}$').hasMatch(v);
  }

  /// Validates a Genius song page URL for the optional second Discord action button.
  static bool isValidGeniusUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || uri.scheme != 'https' || uri.userInfo.isNotEmpty) return false;
    final host = uri.host.toLowerCase();
    return host == 'genius.com' || host == 'www.genius.com';
  }

  /// Validates an artist/channel URL on YouTube Music for `state_url`.
  static bool isValidYtmUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri.tryParse(trimmed);
    return uri != null && uri.scheme == 'https' && uri.userInfo.isNotEmpty == false && uri.host == 'music.youtube.com';
  }

  /// Builds a modern Discord `SET_ACTIVITY` payload for music playback.
  static Map<String, dynamic> buildListeningActivity({
    required String title,
    required String artist,
    required String album,
    required String coverUrl,
    String trackUrl = '',
    String artistUrl = '',
    String geniusUrl = '',
    required int startEpoch,
    required int endEpoch,
  }) {
    final details = _normalizeActivityText(title, 128);
    final state = _normalizeActivityText(artist.isNotEmpty ? artist : 'YouTube Music', 128);
    final distinctAlbum = album.trim().isNotEmpty && album.trim().toLowerCase() != title.trim().toLowerCase();
    final largeText = _normalizeActivityText(distinctAlbum ? album : 'YouTube Music', 128);

    final timestamps = <String, dynamic>{'start': startEpoch};
    if (endEpoch > startEpoch) {
      timestamps['end'] = endEpoch;
    }

    final assets = <String, dynamic>{'large_text': largeText};
    if (isValidHttpsImageUrl(coverUrl)) {
      assets['large_image'] = coverUrl.trim();
    }

    final hasTrackUrl = isValidYtmTrackUrl(trackUrl);
    if (hasTrackUrl) {
      assets['large_url'] = trackUrl.trim();
    }

    final activity = <String, dynamic>{
      'type': 2, // LISTENING
      'status_display_type': 2, // Show track title (`details`) in member list
      'details': details,
      'state': state,
      'timestamps': timestamps,
      'assets': assets,
    };

    if (hasTrackUrl) {
      activity['details_url'] = trackUrl.trim();
    }
    if (isValidYtmUrl(artistUrl)) {
      activity['state_url'] = artistUrl.trim();
    }

    final buttons = <Map<String, String>>[];
    if (hasTrackUrl) {
      buttons.add({'label': 'Listen on YouTube Music', 'url': trackUrl.trim()});
    }
    if (isValidGeniusUrl(geniusUrl) && buttons.length < 2) {
      buttons.add({'label': 'Song Story', 'url': geniusUrl.trim()});
    }
    if (buttons.isNotEmpty) {
      activity['buttons'] = buttons;
    }

    return activity;
  }

  void _setStatus(DiscordStatus next) {
    if (status == next) return;
    status = next;
    onStatusChanged?.call(next);
  }

  void _setConnected(bool value) {
    if (value) {
      _retryTimer?.cancel();
      _retryAttempt = 0;
    }
    final changed = isConnected != value;
    isConnected = value;
    if (value) {
      _setStatus(DiscordStatus.connected);
    } else if (!isEnabled || _clientId.isEmpty) {
      _setStatus(DiscordStatus.disabled);
    } else {
      _setStatus(DiscordStatus.waiting);
    }
    if (changed) {
      onConnectionChanged?.call(value);
    }
  }

  void _scheduleReconnect() {
    if (_isDisposed || !isEnabled || _clientId.isEmpty || _ipc.isConnected) return;
    _setStatus(DiscordStatus.waiting);
    _retryTimer?.cancel();
    const delaysMs = [1000, 2000, 4000, 8000, 10000];
    final delayMs = delaysMs[_retryAttempt.clamp(0, delaysMs.length - 1)];
    _retryAttempt++;
    _retryTimer = Timer(Duration(milliseconds: delayMs), () {
      if (_isDisposed || !isEnabled || _clientId.isEmpty || _ipc.isConnected) return;
      _connectNow();
    });
  }

  Future<void> _connectNow() async {
    _setStatus(DiscordStatus.connecting);
    _enqueue(() async {
      if (_isDisposed || !isEnabled || _clientId.isEmpty) return;
      final ok = await _ipc.connect(_clientId);
      _setConnected(ok);
      if (!ok) {
        _scheduleReconnect();
      }
    });
  }

  void reconnect() {
    if (_isDisposed || !isEnabled || _clientId.isEmpty) return;
    _retryTimer?.cancel();
    _retryAttempt = 0;
    _connectNow();
  }

  void initialize([String? clientIdOverride]) {
    if (_isDisposed) return;
    final id = (clientIdOverride ?? defaultClientId).trim();
    if (!RegExp(r'^\d{17,20}$').hasMatch(id)) {
      _setConnected(false);
      isEnabled = false;
      return;
    }

    _clientId = id;
    isEnabled = true;
    _retryAttempt = 0;
    _connectNow();
  }

  void setEnabled(bool enabled) {
    isEnabled = enabled;
    if (!enabled) {
      _retryTimer?.cancel();
      _clearDebounce?.cancel();
      _setStatus(DiscordStatus.disabled);
      clear();
    } else if (!_ipc.isConnected) {
      reconnect();
    } else {
      _setStatus(DiscordStatus.connected);
    }
  }

  void updatePresence({
    required String title,
    required String artist,
    required String album,
    required String coverUrl,
    String trackUrl = '',
    String artistUrl = '',
    String geniusUrl = '',
    required double position,
    required double duration,
    required bool isPlaying,
    bool force = false,
  }) {
    if (_isDisposed || !isEnabled || _clientId.isEmpty) return;

    if (!isPlaying) {
      _clearDebounce?.cancel();
      _clearDebounce = Timer(const Duration(milliseconds: 1500), () {
        if (!_isDisposed) clear();
      });
      return;
    }

    _clearDebounce?.cancel();
    final trackId = '$title|$artist';
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final expectedStart = nowSec - position.round();
    final expectedEnd = duration > 0 ? expectedStart + duration.round() : 0;

    final trackChanged = trackId != _currentTrackId;
    final positionJumped = (position - _lastKnownPosition).abs() > 2.5;
    final expectedDuration = duration > 0 ? duration.round() : 0;
    final currentDuration = _currentEndEpoch > _currentStartEpoch ? (_currentEndEpoch - _currentStartEpoch) : 0;
    final durationChanged = expectedDuration > 0 && (expectedDuration - currentDuration).abs() > 2;
    if (!force && !trackChanged && !positionJumped && !durationChanged && _currentStartEpoch > 0 && _ipc.isConnected) {
      _lastKnownPosition = position;
      return;
    }

    _currentTrackId = trackId;
    _currentStartEpoch = expectedStart;
    _currentEndEpoch = expectedEnd;
    _lastKnownPosition = position;

    final activity = buildListeningActivity(
      title: title,
      artist: artist,
      album: album,
      coverUrl: coverUrl,
      trackUrl: trackUrl,
      artistUrl: artistUrl,
      geniusUrl: geniusUrl,
      startEpoch: _currentStartEpoch,
      endEpoch: _currentEndEpoch,
    );

    _enqueue(() async {
      if (_isDisposed || !isEnabled) return;
      if (!_ipc.isConnected) {
        final ok = await _ipc.connect(_clientId);
        _setConnected(ok);
        if (!ok) {
          _scheduleReconnect();
          return;
        }
      }
      final sent = await _ipc.setActivity(activity);
      if (!sent) {
        _setConnected(false);
        _scheduleReconnect();
      }
    });
  }

  void clear() {
    _clearDebounce?.cancel();
    _currentTrackId = '';
    _currentStartEpoch = 0;
    _currentEndEpoch = 0;
    _lastKnownPosition = 0;
    if (_isDisposed || !_ipc.isConnected) return;
    _enqueue(() async {
      await _ipc.setActivity(null);
    });
  }

  void _enqueue(Future<void> Function() op) {
    _queue = _queue.then((_) => op()).catchError((Object e) {
      if (kDebugMode) debugPrint('[DiscordService] $e');
    });
  }

  /// Clears presence and closes the IPC pipe immediately before process exit.
  Future<void> shutdown() async {
    if (_isDisposed) return;
    _isDisposed = true;
    _retryTimer?.cancel();
    _clearDebounce?.cancel();
    _currentTrackId = '';
    _currentStartEpoch = 0;
    _currentEndEpoch = 0;
    _lastKnownPosition = 0;
    isConnected = false;
    isEnabled = false;
    _setStatus(DiscordStatus.disabled);
    final completer = Completer<void>();
    _enqueue(() async {
      try {
        if (_ipc.isConnected) {
          await _ipc.setActivity(null);
        }
        await _ipc.close();
      } finally {
        if (!completer.isCompleted) completer.complete();
      }
    });
    return completer.future;
  }

  void dispose() {
    shutdown();
  }
}
