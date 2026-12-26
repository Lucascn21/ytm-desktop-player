class LyricLine {
  final Duration timestamp;
  final String text;

  LyricLine({required this.timestamp, required this.text});

  static List<LyricLine> parseLrc(String lrc) {
    if (lrc.isEmpty) return [];
    final lines = <LyricLine>[];
    final regExp = RegExp(r'\[(\d{2}):(\d{2})\.(\d{2,3})\](.*)');

    for (final raw in lrc.split('\n')) {
      final match = regExp.firstMatch(raw.trim());
      if (match != null) {
        final m = int.parse(match.group(1)!);
        final s = int.parse(match.group(2)!);
        final msStr = match.group(3)!;
        final ms = msStr.length == 2 ? int.parse(msStr) * 10 : int.parse(msStr);
        final text = match.group(4)!.trim();

        if (text.isNotEmpty) {
          lines.add(LyricLine(
            timestamp: Duration(minutes: m, seconds: s, milliseconds: ms),
            text: text,
          ));
        }
      }
    }
    lines.sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return lines;
  }
}

class SongInfo {
  final String title;
  final String artist;
  final String album;
  final String coverUrl;
  double duration;
  double position;
  bool isPlaying;
  String syncedLyrics;
  String plainLyrics;
  List<LyricLine> lyrics;

  SongInfo({
    required this.title,
    required this.artist,
    required this.album,
    required this.coverUrl,
    required this.duration,
    required this.position,
    required this.isPlaying,
    this.syncedLyrics = '',
    this.plainLyrics = '',
    List<LyricLine>? lyrics,
  }) : lyrics = lyrics ?? LyricLine.parseLrc(syncedLyrics);

  SongInfo copyWith({
    String? title,
    String? artist,
    String? album,
    String? coverUrl,
    double? duration,
    double? position,
    bool? isPlaying,
    String? syncedLyrics,
    String? plainLyrics,
  }) {
    final nextSynced = syncedLyrics ?? this.syncedLyrics;
    final nextLyrics = syncedLyrics != null && syncedLyrics != this.syncedLyrics
        ? LyricLine.parseLrc(nextSynced)
        : lyrics;
    return SongInfo(
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      coverUrl: coverUrl ?? this.coverUrl,
      duration: duration ?? this.duration,
      position: position ?? this.position,
      isPlaying: isPlaying ?? this.isPlaying,
      syncedLyrics: nextSynced,
      plainLyrics: plainLyrics ?? this.plainLyrics,
      lyrics: nextLyrics,
    );
  }

  int get currentLyricIndex {
    if (lyrics.isEmpty) return -1;
    final currentMs = (position * 1000).toInt();
    for (int i = lyrics.length - 1; i >= 0; i--) {
      if (currentMs >= lyrics[i].timestamp.inMilliseconds) {
        return i;
      }
    }
    return -1;
  }
}
