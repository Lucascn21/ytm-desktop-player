import 'dart:convert';

/// Jerarquía sellada (Dart 3 Sealed Classes) para telemetría 100% type-safe del reproductor.
sealed class PlayerEvent {
  const PlayerEvent();

  static PlayerEvent? fromDynamic(dynamic rawMsg) {
    if (rawMsg == null) return null;
    try {
      final Map<String, dynamic> map;
      if (rawMsg is Map) {
        map = Map<String, dynamic>.from(rawMsg);
      } else if (rawMsg is String) {
        final decoded = jsonDecode(rawMsg);
        if (decoded is! Map) return null;
        map = Map<String, dynamic>.from(decoded);
      } else {
        return null;
      }

      final type = map['type'] as String?;
      final data = map['data'] != null ? Map<String, dynamic>.from(map['data']) : <String, dynamic>{};

      final title = (data['title'] ?? '').toString().trim();
      final artist = (data['artist'] ?? '').toString().trim();
      final album = (data['album'] ?? '').toString().trim();
      final coverUrl = (data['coverUrl'] ?? '').toString().trim();
      final trackUrl = (data['trackUrl'] ?? '').toString().trim();
      final duration = (data['duration'] as num?)?.toDouble() ?? 0.0;
      final position = (data['position'] as num?)?.toDouble() ?? 0.0;
      final isPlaying = data['isPlaying'] == true;
      final likeStatus = (data['likeStatus'] ?? 'INDIFFERENT').toString();
      final isShuffle = data['isShuffle'] == true;
      final repeatMode = (data['repeatMode'] ?? 'NONE').toString();
      final rawVolume = data['volume'] is num ? (data['volume'] as num).toDouble() : null;
      final volume = (rawVolume != null && rawVolume.isFinite) ? rawVolume.clamp(0.0, 1.0) : 1.0;
      final isMuted = data['isMuted'] == true;

      if (title.isEmpty) return const PlayerIdleEvent();

      return switch (type) {
        'track_change' => TrackChangeEvent(
            title: title,
            artist: artist,
            album: album,
            coverUrl: coverUrl,
            trackUrl: trackUrl,
            duration: duration,
            position: position,
            isPlaying: isPlaying,
            likeStatus: likeStatus,
            isShuffle: isShuffle,
            repeatMode: repeatMode,
            volume: volume,
            isMuted: isMuted,
          ),
        'playback_tick' => PlaybackTickEvent(
            title: title,
            artist: artist,
            album: album,
            coverUrl: coverUrl,
            trackUrl: trackUrl,
            duration: duration,
            position: position,
            isPlaying: isPlaying,
            likeStatus: likeStatus,
            isShuffle: isShuffle,
            repeatMode: repeatMode,
            volume: volume,
            isMuted: isMuted,
          ),
        _ => const PlayerIdleEvent(),
      };
    } catch (_) {
      return null;
    }
  }
}

final class TrackChangeEvent extends PlayerEvent {
  final String title;
  final String artist;
  final String album;
  final String coverUrl;
  final String trackUrl;
  final double duration;
  final double position;
  final bool isPlaying;
  final String likeStatus;
  final bool isShuffle;
  final String repeatMode;
  final double volume;
  final bool isMuted;

  const TrackChangeEvent({
    required this.title,
    required this.artist,
    required this.album,
    required this.coverUrl,
    this.trackUrl = '',
    required this.duration,
    required this.position,
    required this.isPlaying,
    this.likeStatus = 'INDIFFERENT',
    this.isShuffle = false,
    this.repeatMode = 'NONE',
    this.volume = 1.0,
    this.isMuted = false,
  });
}

final class PlaybackTickEvent extends PlayerEvent {
  final String title;
  final String artist;
  final String album;
  final String coverUrl;
  final String trackUrl;
  final double duration;
  final double position;
  final bool isPlaying;
  final String likeStatus;
  final bool isShuffle;
  final String repeatMode;
  final double volume;
  final bool isMuted;

  const PlaybackTickEvent({
    required this.title,
    required this.artist,
    required this.album,
    required this.coverUrl,
    this.trackUrl = '',
    required this.duration,
    required this.position,
    required this.isPlaying,
    this.likeStatus = 'INDIFFERENT',
    this.isShuffle = false,
    this.repeatMode = 'NONE',
    this.volume = 1.0,
    this.isMuted = false,
  });
}

final class PlayerIdleEvent extends PlayerEvent {
  const PlayerIdleEvent();
}
