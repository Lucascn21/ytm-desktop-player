import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../contracts/platform_webview.dart';
import '../ytm_bridge.dart';

/// Implementación de WebView para Android utilizando Android System WebView (Chromium).
class AndroidPlatformWebView implements PlatformWebView {
  late final WebViewController _controller;
  bool _isDisposed = false;
  bool _isInitialized = false;

  @override
  Future<void> initialize({
    required void Function(dynamic rawMsg) onMessage,
    void Function(String error)? onError,
  }) async {
    try {
      final params = PlatformWebViewControllerCreationParams();
      _controller = WebViewController.fromPlatformCreationParams(params);

      _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      _controller.setBackgroundColor(const Color(0xFF0F0F12));

      // Habilitar reproducción multimedia automática sin requerir toque de usuario
      if (_controller.platform is AndroidWebViewController) {
        final androidController = _controller.platform as AndroidWebViewController;
        androidController.setMediaPlaybackRequiresUserGesture(false);
      }

      // Canal de comunicación JS -> Flutter
      _controller.addJavaScriptChannel(
        'FlutterBridge',
        onMessageReceived: (JavaScriptMessage message) {
          if (!_isDisposed) {
            onMessage(message.message);
          }
        },
      );

      _controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (NavigationRequest request) {
            final uri = Uri.tryParse(request.url);
            if (uri == null) return NavigationDecision.prevent;
            if (uri.scheme != 'https') return NavigationDecision.prevent;
            final host = uri.host.toLowerCase();
            const allowedHosts = {
              'music.youtube.com',
              'accounts.google.com',
              'accounts.youtube.com',
              'www.youtube.com',
              'm.youtube.com',
              'consent.youtube.com',
              'consent.google.com',
            };
            if (allowedHosts.contains(host) || host.endsWith('.googleusercontent.com')) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
          onPageFinished: (String url) async {
            if (_isDisposed) return;
            final uri = Uri.tryParse(url);
            if (uri == null || uri.scheme != 'https' || uri.host.toLowerCase() != 'music.youtube.com') {
              return;
            }
            try {
              await _controller.runJavaScript(YTMBridge.injectionScript);
            } catch (_) {}
          },
          onWebResourceError: (WebResourceError error) {
            onError?.call('Android WebView error: ${error.description}');
          },
        ),
      );

      await _controller.loadRequest(Uri.parse('https://music.youtube.com'));
      _isInitialized = true;
    } catch (e) {
      onError?.call('Failed to initialize WebView on Android: $e');
      rethrow;
    }
  }

  @override
  Future<void> executeScript(String script) async {
    if (_isDisposed || !_isInitialized) return;
    try {
      await _controller.runJavaScript(script);
    } catch (_) {}
  }

  @override
  Future<void> loadUrl(String url) async {
    if (_isDisposed || !_isInitialized) return;
    try {
      await _controller.loadRequest(Uri.parse(url));
    } catch (_) {}
  }

  @override
  Widget buildWidget({required bool isReady, required bool offstage}) {
    if (!isReady || !_isInitialized) return const SizedBox.shrink();
    return Offstage(
      offstage: offstage,
      child: WebViewWidget(controller: _controller),
    );
  }

  @override
  Future<void> dispose() async {
    _isDisposed = true;
  }
}
