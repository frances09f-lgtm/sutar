import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One release the phone can move to.
class UpdateInfo {
  const UpdateInfo({
    required this.version,
    required this.notes,
    required this.downloadUrl,
    required this.sizeBytes,
  });

  final String version;
  final String notes;
  final String downloadUrl;
  final int sizeBytes;

  String get sizeLabel =>
      '${(sizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

/// Checks a public release feed and installs the APK through Android's own
/// installer, so the shop never has to open a browser.
class Updater {
  Updater._();

  /// Public feed: a small JSON file next to the APK, readable without a token.
  /// Each build has its own feed: the yard owner's app reads latest.json,
  /// Aditya's build reads its own file, so one release never lands on the
  /// other phone. Set at build time with --dart-define=SUTAR_FEED_URL=...
  static const String feedUrl = String.fromEnvironment(
    'SUTAR_FEED_URL',
    defaultValue:
        'https://raw.githubusercontent.com/frances09f-lgtm/sutar/main/feed/latest.json',
  );
  static const Duration checkEvery = Duration(hours: 4);
  static const String _lastCheckKey = 'update_last_check';

  /// Android install handoff: the app's own FileProvider, so the installer
  /// always gets a readable content:// URI, and a blocked install comes back
  /// as an error instead of silence.
  static const MethodChannel _installChannel = MethodChannel('sutar/update');

  static String? _currentVersion;

  /// Tests only: answer the feed without a network call.
  @visibleForTesting
  static String? debugFeedBody;

  /// Tests only: pretend the phone runs another version.
  @visibleForTesting
  static void debugSetCurrentVersion(String version) =>
      _currentVersion = version;

  static Future<String> currentVersion() async {
    if (_currentVersion != null) return _currentVersion!;
    final PackageInfo info = await PackageInfo.fromPlatform();
    _currentVersion = info.version;
    return _currentVersion!;
  }

  /// Null when the phone is already on the newest release, or the feed cannot
  /// be reached.
  static Future<UpdateInfo?> check({bool ignoreThrottle = false}) async {
    if (!ignoreThrottle) {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final int last = prefs.getInt(_lastCheckKey) ?? 0;
      final DateTime checkedAt = DateTime.fromMillisecondsSinceEpoch(last);
      if (DateTime.now().difference(checkedAt) < checkEvery) return null;
      await prefs.setInt(_lastCheckKey, DateTime.now().millisecondsSinceEpoch);
    }
    final String body;
    if (debugFeedBody != null) {
      body = debugFeedBody!;
    } else {
      final http.Response response = await http.get(
        Uri.parse(feedUrl),
        headers: <String, String>{'Accept': 'application/vnd.github+json'},
      ).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) return null;
      body = response.body;
    }
    final Object? decoded = jsonDecode(body);
    if (decoded is! Map<String, Object?>) return null;

    final String version =
        '${decoded['version'] ?? ''}'.replaceAll('v', '').trim();
    if (version.isEmpty) return null;
    if (compareVersions(version, await currentVersion()) <= 0) return null;
    final String url = '${decoded['url'] ?? ''}';
    if (url.isEmpty) return null;
    return UpdateInfo(
      version: version,
      notes: '${decoded['notes'] ?? ''}'.trim(),
      downloadUrl: url,
      sizeBytes: (decoded['size'] as num?)?.toInt() ?? 0,
    );
  }

  /// 1.2.10 is newer than 1.2.9.
  static int compareVersions(String a, String b) {
    final List<int> left =
        a.split('.').map((String s) => int.tryParse(s) ?? 0).toList();
    final List<int> right =
        b.split('.').map((String s) => int.tryParse(s) ?? 0).toList();
    for (int i = 0; i < 3; i++) {
      final int l = i < left.length ? left[i] : 0;
      final int r = i < right.length ? right[i] : 0;
      if (l != r) return l.compareTo(r);
    }
    return 0;
  }

  /// Downloads the APK and reports 0..1 as it goes.
  static Future<File> download(UpdateInfo info,
      {void Function(double)? onProgress}) async {
    final Directory dir = await getTemporaryDirectory();
    final File file = File(p.join(dir.path, 'sutar-${info.version}.apk'));
    if (await file.exists()) await file.delete();
    final http.Client client = http.Client();
    try {
      final http.StreamedResponse response =
          await client.send(http.Request('GET', Uri.parse(info.downloadUrl)));
      if (response.statusCode != 200) {
        throw Exception('download failed: ${response.statusCode}');
      }
      final int total = response.contentLength ?? info.sizeBytes;
      int received = 0;
      final IOSink sink = file.openWrite();
      await for (final List<int> chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) onProgress?.call(received / total);
      }
      await sink.close();
    } finally {
      client.close();
    }
    if (!await file.exists()) {
      throw Exception('download was empty');
    }
    final int length = await file.length();
    if (length < 1024) {
      throw Exception('download was empty');
    }
    // A half-finished download is the most common way Android refuses a file
    // ("app not installed"), so the size has to match the feed exactly.
    if (info.sizeBytes > 0 && length != info.sizeBytes) {
      await file.delete();
      throw Exception(
          'download was incomplete ($length of ${info.sizeBytes} bytes)');
    }
    await verify(file);
    return file;
  }

  /// Reads the downloaded file as an APK and refuses it when it is not this
  /// app's own newer build: another package, an older version code, or a
  /// different signing key. Android would otherwise answer "App not installed"
  /// and say nothing about why.
  static Future<void> verify(File file) async {
    try {
      await _installChannel.invokeMethod<Map<Object?, Object?>>(
          'verifyApk', <String, String>{'path': file.path});
    } on PlatformException catch (error) {
      throw Exception(error.message ?? error.code);
    } on MissingPluginException {
      return;
    }
  }

  /// True when Android will let this app install an APK. Before Android 8
  /// there is no such switch; from 8 on the user has to allow
  /// "Install unknown apps" for SUTAR once, and only the user can do it.
  static Future<bool> canInstall() async {
    try {
      final bool? allowed =
          await _installChannel.invokeMethod<bool>('canInstall');
      return allowed ?? false;
    } on MissingPluginException {
      return true;
    } catch (error) {
      debugPrint('canInstall: $error');
      return false;
    }
  }

  /// Android's own "Install unknown apps" screen for this app.
  static Future<void> openInstallSettings() async {
    try {
      await _installChannel.invokeMethod<void>('openInstallSettings');
    } catch (error) {
      debugPrint('openInstallSettings: $error');
    }
  }

  /// Hands the APK to Android's installer. Returns true when it opened.
  static Future<bool> install(File file) async {
    if (!await canInstall()) return false;
    try {
      await _installChannel.invokeMethod<void>(
          'installApk', <String, String>{'path': file.path});
      return true;
    } on PlatformException catch (error) {
      debugPrint('installer: ${error.code} ${error.message}');
      return false;
    } on MissingPluginException {
      final OpenResult result = await OpenFilex.open(file.path,
          type: 'application/vnd.android.package-archive');
      debugPrint('installer: ${result.type} ${result.message}');
      return result.type == ResultType.done;
    }
  }
}
