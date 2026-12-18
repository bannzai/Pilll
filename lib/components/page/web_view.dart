import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:pilll/components/page/horizontal_safe_area_page.dart';

class WebViewPage extends StatefulWidget {
  final String title;
  final String url;

  const WebViewPage({super.key, required this.title, required this.url});

  @override
  State<WebViewPage> createState() => _WebViewPageState();
}

class _WebViewPageState extends State<WebViewPage> {
  late WebViewController webViewController;

  @override
  void initState() {
    super.initState();
    webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return horizontalSafeAreaPage(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      scaffold: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.title,
            style: const TextStyle(color: Colors.black, fontSize: 14),
          ),
          elevation: 2,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: WebViewWidget(controller: webViewController),
      ),
    );
  }
}

extension WebViewPageRoute on WebViewPage {
  static Route<dynamic> route({required String title, required String url}) {
    return MaterialPageRoute(
      settings: const RouteSettings(name: 'WebViewPage'),
      builder: (_) => WebViewPage(title: title, url: url),
    );
  }
}
