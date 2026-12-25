import 'package:flutter/services.dart';

/// Servicio nativo para escuchar teclas multimedia de Windows (Global Media Keys).
/// Permite controlar la reproducción con el teclado físico con la app minimizada o sin foco.
class MediaKeysService {
  static const MethodChannel _channel = MethodChannel('io.github.lucascn21.ytm_desktop_player/media_keys');

  VoidCallback? onPlayPause;
  VoidCallback? onNextTrack;
  VoidCallback? onPrevTrack;
  VoidCallback? onStop;

  void initialize() {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'playPause':
          onPlayPause?.call();
          break;
        case 'nextTrack':
          onNextTrack?.call();
          break;
        case 'prevTrack':
          onPrevTrack?.call();
          break;
        case 'stop':
          onStop?.call();
          break;
      }
    });
  }

  void dispose() {
    _channel.setMethodCallHandler(null);
  }
}
