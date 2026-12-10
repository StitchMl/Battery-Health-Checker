import 'package:url_launcher/url_launcher.dart';

/// Settings deep links are not identical on all Windows builds.
class WindowsPowerLinks {
  final Future<bool> Function(Uri) _launch;

  WindowsPowerLinks({Future<bool> Function(Uri)? launch})
    : _launch = launch ?? _launchExternal;

  static Future<bool> _launchExternal(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  static const _power = [
    'ms-settings:powersleep',
    'ms-settings:batterysaver',
    'ms-settings:',
  ];

  Future<bool> openPower() => _firstSupported(_power);

  Future<bool> openUsage() =>
      _firstSupported(['ms-settings:batterysaver-usagedetails', ..._power]);

  Future<bool> _firstSupported(List<String> routes) async {
    for (final route in routes) {
      try {
        if (await _launch(Uri.parse(route))) return true;
      } catch (_) {
        // The Windows shell can reject a deep link even when Settings exists.
      }
    }
    return false;
  }
}
