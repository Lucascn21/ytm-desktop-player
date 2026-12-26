import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;

// Definición de estructuras de C compatibles con discord-rpc nativo
final class DiscordRichPresence extends Struct {
  external Pointer<Utf8> state;
  external Pointer<Utf8> details;
  @Int64()
  external int startTimestamp;
  @Int64()
  external int endTimestamp;
  external Pointer<Utf8> largeImageKey;
  external Pointer<Utf8> largeImageText;
  external Pointer<Utf8> smallImageKey;
  external Pointer<Utf8> smallImageText;
  external Pointer<Utf8> partyId;
  @Int32()
  external int partySize;
  @Int32()
  external int partyMax;
  external Pointer<Utf8> matchSecret;
  external Pointer<Utf8> joinSecret;
  external Pointer<Utf8> spectateSecret;
  @Int8()
  external int instance;
}

final class DiscordEventHandlers extends Struct {
  external Pointer<Void> ready;
  external Pointer<Void> disconnected;
  external Pointer<Void> errored;
  external Pointer<Void> joinGame;
  external Pointer<Void> spectateGame;
  external Pointer<Void> joinRequest;
}

typedef _DiscordInitC = Void Function(
    Pointer<Utf8> applicationId, Pointer<DiscordEventHandlers> handlers, Int32 autoRegister, Pointer<Utf8> optionalSteamId);
typedef _DiscordInitDart = void Function(
    Pointer<Utf8> applicationId, Pointer<DiscordEventHandlers> handlers, int autoRegister, Pointer<Utf8> optionalSteamId);

typedef _DiscordUpdateC = Void Function(Pointer<DiscordRichPresence> presence);
typedef _DiscordUpdateDart = void Function(Pointer<DiscordRichPresence> presence);

typedef _DiscordVoidC = Void Function();
typedef _DiscordVoidDart = void Function();

class DiscordService {
  static const String defaultClientId = String.fromEnvironment('DISCORD_CLIENT_ID', defaultValue: '');

  DynamicLibrary? _dll;
  Pointer<DiscordEventHandlers>? _handlers;
  _DiscordInitDart? _init;
  _DiscordUpdateDart? _update;
  _DiscordVoidDart? _runCallbacks;
  _DiscordVoidDart? _clear;
  _DiscordVoidDart? _shutdown;
  Timer? _callbackTimer;
  Timer? _clearDebounce;
  String _currentTrackId = '';
  int _currentStartEpoch = 0;
  double _lastKnownPosition = 0;

  bool isConnected = false;
  bool isEnabled = true;

  static String truncateUtf8(String input, int maxBytes) {
    if (maxBytes <= 0 || input.isEmpty) return '';
    final bytes = utf8.encode(input);
    if (bytes.length <= maxBytes) return input;
    var used = 0;
    final sb = StringBuffer();
    for (final rune in input.runes) {
      final char = String.fromCharCode(rune);
      final len = utf8.encode(char).length;
      if (used + len > maxBytes) break;
      sb.write(char);
      used += len;
    }
    return sb.toString();
  }

  void _startCallbackTimer() {
    _callbackTimer?.cancel();
    if (!isConnected || !isEnabled || _runCallbacks == null) return;
    _callbackTimer = Timer.periodic(const Duration(milliseconds: 300), (_) {
      try {
        _runCallbacks?.call();
      } catch (_) {}
    });
  }

  void _stopCallbackTimer() {
    _callbackTimer?.cancel();
    _callbackTimer = null;
  }

  void setEnabled(bool enabled) {
    isEnabled = enabled;
    if (!enabled) {
      _clearDebounce?.cancel();
      _stopCallbackTimer();
      clear();
    } else {
      _startCallbackTimer();
    }
  }

  void initialize([String clientId = defaultClientId]) {
    if (clientId.trim().isEmpty || !RegExp(r'^\d{17,20}$').hasMatch(clientId.trim())) {
      isConnected = false;
      isEnabled = false;
      return;
    }
    try {
      if (Platform.isWindows) {
        final exeDir = p.dirname(Platform.resolvedExecutable);
        final dllCandidate = p.join(exeDir, 'discord-rpc.dll');
        if (!File(dllCandidate).existsSync()) {
          isConnected = false;
          isEnabled = false;
          return;
        }
        _dll = DynamicLibrary.open(dllCandidate);
      } else if (Platform.isAndroid) {
        // En Android busca el binario nativo del Discord Social SDK o RPC
        try {
          _dll = DynamicLibrary.open('libdiscord_social_sdk.so');
        } catch (_) {
          try {
            _dll = DynamicLibrary.open('libdiscord-rpc.so');
          } catch (_) {
            _dll = null;
          }
        }
      }

      if (_dll == null) {
        isConnected = false;
        isEnabled = false;
        return;
      }

      _init = _dll!.lookupFunction<_DiscordInitC, _DiscordInitDart>('Discord_Initialize');
      _update = _dll!.lookupFunction<_DiscordUpdateC, _DiscordUpdateDart>('Discord_UpdatePresence');
      _runCallbacks = _dll!.lookupFunction<_DiscordVoidC, _DiscordVoidDart>('Discord_RunCallbacks');
      _clear = _dll!.lookupFunction<_DiscordVoidC, _DiscordVoidDart>('Discord_ClearPresence');
      _shutdown = _dll!.lookupFunction<_DiscordVoidC, _DiscordVoidDart>('Discord_Shutdown');

      if (_handlers != null) {
        calloc.free(_handlers!);
      }
      _handlers = calloc<DiscordEventHandlers>();
      final cId = clientId.trim().toNativeUtf8();
      try {
        _init!(cId, _handlers!, 0, nullptr);
      } finally {
        calloc.free(cId);
      }

      isConnected = true;
      isEnabled = true;
      _startCallbackTimer();
    } catch (_) {
      isConnected = false;
      isEnabled = false;
    }
  }

  void updatePresence({
    required String title,
    required String artist,
    required String album,
    required String coverUrl,
    required double position,
    required double duration,
    required bool isPlaying,
  }) {
    if (!isConnected || !isEnabled || _update == null) return;

    if (!isPlaying) {
      _clearDebounce?.cancel();
      _clearDebounce = Timer(const Duration(milliseconds: 1500), () {
        clear();
      });
      return;
    }

    _clearDebounce?.cancel();

    Pointer<DiscordRichPresence>? pStruct;
    Pointer<Utf8>? pDetails;
    Pointer<Utf8>? pState;
    Pointer<Utf8>? pLargeKey;
    Pointer<Utf8>? pLargeText;
    Pointer<Utf8>? pSmallKey;
    Pointer<Utf8>? pSmallText;
    try {
      final trackId = '$title|$artist';
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final posDiff = (position - _lastKnownPosition).abs();

      final safePos = position.isFinite && position >= 0 ? position.toInt() : 0;
      if (_currentTrackId != trackId || posDiff > 2.5 || _currentStartEpoch == 0) {
        _currentTrackId = trackId;
        _currentStartEpoch = now - safePos;
      }
      _lastKnownPosition = position.isFinite && position >= 0 ? position : 0;

      pStruct = calloc<DiscordRichPresence>();
      pDetails = truncateUtf8(title, 128).toNativeUtf8();
      pState = truncateUtf8(artist.isNotEmpty ? 'by $artist' : '', 128).toNativeUtf8();
      final coverUri = Uri.tryParse(coverUrl);
      final imgKey = (coverUri != null && coverUri.scheme == 'https')
          ? coverUrl
          : 'https://raw.githubusercontent.com/walkxcode/dashboard-icons/main/png/youtube-music.png';
      pLargeKey = truncateUtf8(imgKey, 255).toNativeUtf8();
      pLargeText = truncateUtf8(album.isNotEmpty ? album : title, 128).toNativeUtf8();
      pSmallKey = truncateUtf8('https://raw.githubusercontent.com/walkxcode/dashboard-icons/main/png/youtube-music.png', 255).toNativeUtf8();
      pSmallText = truncateUtf8('YouTube Music', 128).toNativeUtf8();

      pStruct.ref.details = pDetails;
      pStruct.ref.state = pState;
      pStruct.ref.startTimestamp = _currentStartEpoch;
      pStruct.ref.endTimestamp = 0; // 0 para tiempo transcurrido (elapsed) continuo sin saltos
      pStruct.ref.largeImageKey = pLargeKey;
      pStruct.ref.largeImageText = pLargeText;
      pStruct.ref.smallImageKey = pSmallKey;
      pStruct.ref.smallImageText = pSmallText;

      _update!(pStruct);
      _runCallbacks?.call();
    } catch (_) {
    } finally {
      if (pDetails != null) calloc.free(pDetails);
      if (pState != null) calloc.free(pState);
      if (pLargeKey != null) calloc.free(pLargeKey);
      if (pLargeText != null) calloc.free(pLargeText);
      if (pSmallKey != null) calloc.free(pSmallKey);
      if (pSmallText != null) calloc.free(pSmallText);
      if (pStruct != null) calloc.free(pStruct);
    }
  }

  void clear() {
    _clearDebounce?.cancel();
    _currentTrackId = '';
    _currentStartEpoch = 0;
    _lastKnownPosition = 0;
    try {
      _clear?.call();
    } catch (_) {}
  }

  void dispose() {
    _clearDebounce?.cancel();
    _stopCallbackTimer();
    clear();
    isConnected = false;
    isEnabled = false;
    try {
      _shutdown?.call();
    } catch (_) {}
    if (_handlers != null) {
      calloc.free(_handlers!);
      _handlers = null;
    }
  }
}
