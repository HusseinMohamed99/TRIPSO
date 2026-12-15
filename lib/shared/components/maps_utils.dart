import 'package:url_launcher/url_launcher.dart';

class MapUtils {
  MapUtils._();

  /// Opens a catalogue-supplied map link. Only http(s) URLs with a host
  /// are launched (http upgraded to https); anything else — javascript:,
  /// file:, intent:, malformed — is refused silently instead of handed
  /// to the platform.
  static Future<bool> urlLauncher(Uri url) async {
    if ((url.scheme != 'https' && url.scheme != 'http') || url.host.isEmpty) {
      return false;
    }
    final safe = url.scheme == 'http' ? url.replace(scheme: 'https') : url;
    return launchUrl(safe, mode: LaunchMode.externalApplication);
  }
}
