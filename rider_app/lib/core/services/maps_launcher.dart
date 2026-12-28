import 'package:url_launcher/url_launcher.dart';

// @req UI-MAP-01 @req FR-CALL-01 @req FR-HELP-01 @req FR-SOS-01
abstract class ExternalLauncher {
  Future<bool> openUrl(String url);
}

class UrlExternalLauncher implements ExternalLauncher {
  const UrlExternalLauncher();

  @override
  Future<bool> openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

class FakeExternalLauncher implements ExternalLauncher {
  final List<String> launchedUrls = [];
  bool shouldSucceed = true;

  @override
  Future<bool> openUrl(String url) async {
    launchedUrls.add(url);
    return shouldSucceed;
  }
}
