import 'dart:io';
import 'package:flutter/widgets.dart';

import '../platforms/android_platform_webview.dart';
import '../platforms/windows_platform_webview.dart';

/// Contrato abstracto unificado para el motor web (WebView).
/// Permite desacoplar las llamadas a Windows WebView2 y Android System WebView.
abstract class PlatformWebView {
  /// Crea la instancia adecuada según la plataforma de ejecución.
  factory PlatformWebView.create() {
    if (Platform.isWindows) {
      return WindowsPlatformWebView();
    } else {
      return AndroidPlatformWebView();
    }
  }

  /// Inicializa el entorno y el controlador web con inyección de scripts y canal de mensajes.
  Future<void> initialize({
    required void Function(dynamic rawMsg) onMessage,
    void Function(String error)? onError,
  });

  /// Ejecuta un script de JavaScript en el contexto de la página web.
  Future<void> executeScript(String script);

  /// Carga una URL en el navegador integrado.
  Future<void> loadUrl(String url);

  /// Construye el widget nativo adecuado para la plataforma.
  Widget buildWidget({required bool isReady, required bool offstage});

  /// Libera los recursos nativos del controlador web.
  Future<void> dispose();
}
