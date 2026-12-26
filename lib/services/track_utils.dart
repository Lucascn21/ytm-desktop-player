/// Shared track title normalization and lightweight bounded cache helpers.
String normalizeTrackTitle(String title) {
  return title
      .replaceAll(RegExp(r'\(.*?\)|\[.*?\]'), '')
      .replaceAll(RegExp(r'\b(official|video|audio|lyrics|hd|4k|feat\.?|ft\.?)\b.*', caseSensitive: false), '')
      .replaceAll("'", '')
      .replaceAll('"', '')
      .trim();
}

/// Validates that an image URL is non-empty and uses HTTPS before calling `Image.network`.
bool isValidHttpsImageUrl(String url) {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return false;
  final uri = Uri.tryParse(trimmed);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

/// Simple insertion-ordered LRU cache bounded to [maxEntries].
class BoundedCache<K, V> {
  final int maxEntries;
  final Map<K, V> _map = <K, V>{};

  BoundedCache({this.maxEntries = 150}) : assert(maxEntries > 0);

  V? get(K key) {
    final value = _map.remove(key);
    if (value != null) {
      _map[key] = value;
    }
    return value;
  }

  void set(K key, V value) {
    _map.remove(key);
    _map[key] = value;
    while (_map.length > maxEntries) {
      _map.remove(_map.keys.first);
    }
  }

  int get length => _map.length;
  bool containsKey(K key) => _map.containsKey(key);
}
