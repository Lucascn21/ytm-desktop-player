import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'discord_ipc_client.dart';
import 'track_utils.dart';

/// Pure-Dart Discord Rich Presence service speaking local IPC (`discord-ipc-0..9`).
/// Supports `LISTENING` (type 2), `status_display_type`, and real progress bar timestamps (`start` + `end`).
class DiscordService {
  static const String defaultClientId = String.fromEnvironment('DISCORD_CLIENT_ID', defaultValue: '');

  final DiscordIpcClient _ipc;
  void Function(bool connected)? onConnectionChanged;
  String _clientId = '';
  bool isConnected = false;
  bool isEnabled = true;

  String _currentTrackId = '';
  int _currentStartEpoch = 0;
  int _currentEndEpoch = 0;
  double _lastKnownPosition = 0;
  Timer? _clearDebounce;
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

  /// Builds a modern Discord `SET_ACTIVITY` payload for music playback.
  static Map<String, dynamic> buildListeningActivity({
    required String title,
    required String artist,
    required String album,
    required String coverUrl,
    String trackUrl = '',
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

    final activity = <String, dynamic>{
      'type': 2, // LISTENING
      'status_display_type': 2, // Show track title (`details`) in member list
      'details': details,
      'state': state,
      'timestamps': timestamps,
      'assets': assets,
    };

    if (isValidYtmTrackUrl(trackUrl)) {
      activity['buttons'] = [
        {'label': 'Listen on YouTube Music', 'url': trackUrl.trim()},
      ];
    }

    return activity;
  }

  void _setConnected(bool value) {
    if (isConnected == value) return;
    isConnected = value;
    onConnectionChanged?.call(value);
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
    _enqueue(() async {
      if (_isDisposed || _clientId.isEmpty) return;
      final ok = await _ipc.connect(_clientId);
      _setConnected(ok);
    });
  }

  void setEnabled(bool enabled) {
    isEnabled = enabled;
    if (!enabled) {
      _clearDebounce?.cancel();
      clear();
    }
  }

  void updatePresence({
    required String title,
    required String artist,
    required String album,
    required String coverUrl,
    String trackUrl = '',
    required double position,
    required double duration,
    required bool isPlaying,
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
    if (!trackChanged && !positionJumped && _currentStartEpoch > 0 && _ipc.isConnected) {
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
      startEpoch: _currentStartEpoch,
      endEpoch: _currentEndEpoch,
    );

    _enqueue(() async {
      if (_isDisposed || !isEnabled) return;
      if (!_ipc.isConnected) {
        _setConnected(await _ipc.connect(_clientId));
      }
      if (!_ipc.isConnected) return;
      final sent = await _ipc.setActivity(activity);
      if (!sent) {
        _setConnected(false);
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

  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _clearDebounce?.cancel();
    _currentTrackId = '';
    _currentStartEpoch = 0;
    _currentEndEpoch = 0;
    _lastKnownPosition = 0;
    isConnected = false;
    isEnabled = false;
    _enqueue(() async {
      await _ipc.setActivity(null);
      await _ipc.close();
    });
  }
}
