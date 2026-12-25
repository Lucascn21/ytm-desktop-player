/// Modelo de dominio para el significado, historia, créditos y biografía de una canción.
class SongMeaning {
  final String description;
  final String releaseDate;
  final String albumName;
  final String albumCoverUrl;
  final List<String> genres;
  final int pageviews;
  final String producers;
  final String writers;
  final List<String> performances;
  final String artistName;
  final String artistBio;
  final String artistImageUrl;
  final List<String> samples;
  final List<String> sampledIn;
  final String geniusUrl;

  const SongMeaning({
    required this.description,
    this.releaseDate = '',
    this.albumName = '',
    this.albumCoverUrl = '',
    this.genres = const [],
    this.pageviews = 0,
    this.producers = '',
    this.writers = '',
    this.performances = const [],
    this.artistName = '',
    this.artistBio = '',
    this.artistImageUrl = '',
    this.samples = const [],
    this.sampledIn = const [],
    this.geniusUrl = '',
  });

  bool get hasContent =>
      (description.trim().isNotEmpty && description.trim() != '?') ||
      artistBio.trim().isNotEmpty ||
      writers.isNotEmpty ||
      producers.isNotEmpty;

  static const SongMeaning empty = SongMeaning(description: '');
}
