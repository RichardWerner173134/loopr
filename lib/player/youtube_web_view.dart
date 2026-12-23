import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'youtube_page.dart';
import 'youtube_player.dart';

class YouTubeWebView implements YouTubeBridge {
  YouTubeWebView({required this.onMessage, required this.onConnectionFailed});

  static const _connectionErrors = {
    WebResourceErrorType.connect,
    WebResourceErrorType.hostLookup,
    WebResourceErrorType.io,
    WebResourceErrorType.timeout,
  };

  final void Function(String message) onMessage;
  final VoidCallback onConnectionFailed;
  final WebViewController _controller = WebViewController();

  @override
  Future<void> loadPage(String html, {required String baseUrl}) async {
    await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await _controller.setBackgroundColor(const Color(0xFF000000));
    final platform = _controller.platform;
    if (platform is AndroidWebViewController) {
      await platform.setMediaPlaybackRequiresUserGesture(false);
    }
    await _controller.addJavaScriptChannel(
      youTubeChannelName,
      onMessageReceived: (message) => onMessage(message.message),
    );
    await _controller.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: (request) => request.isMainFrame
            ? NavigationDecision.prevent
            : NavigationDecision.navigate,
        onWebResourceError: _onResourceError,
      ),
    );
    await _controller.loadHtmlString(html, baseUrl: baseUrl);
  }

  void _onResourceError(WebResourceError error) {
    final host = Uri.tryParse(error.url ?? '')?.host ?? '';
    if (host.endsWith('youtube.com') &&
        _connectionErrors.contains(error.errorType)) {
      onConnectionFailed();
    }
  }

  @override
  Future<void> runScript(String script) => _controller.runJavaScript(script);

  @override
  Widget buildView() => WebViewWidget(controller: _controller);

  @override
  Future<void> close() => _controller.loadRequest(Uri.parse('about:blank'));
}
