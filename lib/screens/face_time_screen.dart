import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../main.dart';

class FaceTimeScreen extends StatefulWidget {
  const FaceTimeScreen({super.key});

  @override
  State<FaceTimeScreen> createState() => _FaceTimeScreenState();
}

class _FaceTimeScreenState extends State<FaceTimeScreen> {
  late final DatabaseReference camRef;
  late final WebViewController _controller;
  StreamSubscription<DatabaseEvent>? _camSub;

  String? _streamUrl;
  bool _loadedOnce = false;

  @override
  void initState() {
    super.initState();

    camRef = database.ref('sensors/camera');

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF000000));

    _camSub = camRef.onValue.listen(_onCameraData);
  }

  void _onCameraData(DatabaseEvent event) {
    final value = event.snapshot.value;
    if (value == null) return;

    try {
      final data = Map<String, dynamic>.from(value as Map);

      final raw = data['streamUrl']?.toString();
      if (raw == null) return;

      // 🔒 HARD sanitize (THIS IS CRITICAL)
      final sanitized = raw
          .replaceAll('"', '')
          .replaceAll("'", '')
          .trim();

      if (sanitized.isEmpty) return;

      final url =
          sanitized.startsWith('http') ? sanitized : 'http://$sanitized';

      // Only load ONCE per URL (prevents white/black screen)
      if (_streamUrl != url) {
        _streamUrl = url;
        _loadedOnce = false;
        _loadVideoHtml(url);
      }
    } catch (e) {
      debugPrint('[FaceTime] Firebase parse error: $e');
    }
  }

  void _loadVideoHtml(String streamUrl) {
    if (_loadedOnce) return;
    _loadedOnce = true;

    debugPrint('[FaceTime] Loading MJPEG stream: $streamUrl');

    final html = '''
<!DOCTYPE html>
<html>
  <head>
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <style>
      html, body {
        margin: 0;
        padding: 0;
        width: 100%;
        height: 100%;
        background: black;
        overflow: hidden;
      }
      img {
        width: 100%;
        height: 100%;
        object-fit: cover;
      }
    </style>
  </head>
  <body>
    <img src="$streamUrl" />
  </body>
</html>
''';

    _controller.loadHtmlString(html);
    setState(() {});
  }

  @override
  void dispose() {
    _camSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FaceTime')),
      body: _streamUrl == null
          ? const Center(
              child: Text(
                'Camera offline',
                style: TextStyle(fontSize: 18, color: Colors.black45),
              ),
            )
          : SizedBox.expand(
              child: WebViewWidget(controller: _controller),
            ),
    );
  }
}
