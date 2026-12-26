import 'dart:async';
import 'dart:io';
import 'package:flutter/widgets.dart';
import 'package:path/path.dart' as p;
import 'package:webview_windows/webview_windows.dart';

import '../contracts/platform_webview.dart';
import '../ytm_bridge.dart';

/// Implementación de WebView para Windows Desktop utilizando Microsoft Edge WebView2.
class WindowsPlatformWebView implements PlatformWebView {
  static const int _maxMessageLength = 65536;
  final WebviewController _controller = WebviewController();
  StreamSubscription<dynamic>? _webMessageSub;
  StreamSubscription<WebErrorStatus>? _loadErrorSub;
  bool _isDisposed = false;
  bool _isInitialized = false;
  bool _retriedAfterError = false;

  @override
  Future<void> initialize({
    required void Function(dynamic rawMsg) onMessage,
    void Function(String error)? onError,
  }) async {
    var controllerInitialized = false;
    try {
      final localAppData = Platform.environment['LOCALAPPDATA']?.trim() ?? '';
      if (localAppData.isEmpty) {
        throw StateError('LOCALAPPDATA is not set; unable to create the secure WebView2 profile.');
      }
      final userDataPath = p.join(localAppData, 'flutter_webview_windows', 'ytm_desktop_player');

      await WebviewController.initializeEnvironment(
        userDataPath: userDataPath,
        additionalArguments:
            '--disable-extensions --disable-background-networking --disable-features=Translate,OptimizationHints,MediaRouter,AudioServiceOutOfProcess',
      );

      await _controller.initialize();
      controllerInitialized = true;
      _webMessageSub = _controller.webMessage.listen((msg) {
        if (_isDisposed) return;
        if (msg is String && msg.length > _maxMessageLength) return;
        if (msg is! String && msg is! Map) return;
        onMessage(msg);
      });
      _loadErrorSub = _controller.onLoadError.listen((status) {
        if (_isDisposed) return;
        if (!_retriedAfterError) {
          _retriedAfterError = true;
          _controller.loadUrl('https://music.youtube.com');
          return;
        }
        onError?.call('WebView2 load error: ${status.name}');
      });

      await _controller.addScriptToExecuteOnDocumentCreated(YTMBridge.injectionScript);
      await _controller.loadUrl('https://music.youtube.com');
      _isInitialized = true;
    } catch (e) {
      await _webMessageSub?.cancel();
      _webMessageSub = null;
      await _loadErrorSub?.cancel();
      _loadErrorSub = null;
      if (controllerInitialized) {
        try {
          await _controller.dispose();
        } catch (_) {}
      }
      onError?.call('Failed to initialize WebView2 on Windows: $e');
      rethrow;
    }
  }

  @override
  Future<void> executeScript(String script) async {
    if (_isDisposed || !_isInitialized) return;
    try {
      await _controller.executeScript(script);
    } catch (_) {}
  }

  @override
  Future<void> loadUrl(String url) async {
    if (_isDisposed || !_isInitialized) return;
    try {
      await _controller.loadUrl(url);
    } catch (_) {}
  }

  @override
  Widget buildWidget({required bool isReady, required bool offstage}) {
    if (!isReady || !_isInitialized) return const SizedBox.shrink();
    return Offstage(
      offstage: offstage,
      child: Webview(_controller),
    );
  }

  @override
  Future<void> dispose() async {
    _isDisposed = true;
    await _webMessageSub?.cancel();
    _webMessageSub = null;
    await _loadErrorSub?.cancel();
    _loadErrorSub = null;
    if (_isInitialized) {
      try {
        await _controller.dispose();
      } catch (_) {}
    }
  }
}
