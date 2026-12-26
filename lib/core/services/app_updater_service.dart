import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class AppUpdateInfo {
  const AppUpdateInfo({
    required this.latestVersion,
    required this.apkDownloadUrl,
    required this.releaseNotes,
    required this.hasUpdate,
  });

  final String latestVersion;
  final String? apkDownloadUrl;
  final String releaseNotes;
  final bool hasUpdate;
}

class AppUpdaterService {
  AppUpdaterService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String currentVersion = '1.0.0-b4';
  static const String _latestReleaseApi =
      'https://api.github.com/repos/ihsanb2007-coder/app/releases/latest';
  static const MethodChannel _channel = MethodChannel(
    'com.focushq.app/wellbeing',
  );

  Future<AppUpdateInfo> checkForUpdates() async {
    try {
      final resp = await _client.get(
        Uri.parse(_latestReleaseApi),
        headers: {'Accept': 'application/vnd.github+json'},
      );
      if (resp.statusCode != 200) {
        return const AppUpdateInfo(
          latestVersion: currentVersion,
          apkDownloadUrl: null,
          releaseNotes: 'No published release found yet.',
          hasUpdate: false,
        );
      }

      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final tagName = (data['tag_name'] as String?) ?? currentVersion;
      final normalizedLatest = tagName.replaceFirst(RegExp(r'^v'), '');
      final body = (data['body'] as String?) ?? 'Latest FOCUS HQ release.';

      String? apkUrl;
      final assets = (data['assets'] as List?) ?? const [];
      for (final asset in assets) {
        if (asset is Map<String, dynamic>) {
          final name = (asset['name'] as String?) ?? '';
          if (name.endsWith('.apk')) {
            apkUrl = asset['browser_download_url'] as String?;
            break;
          }
        }
      }

      final hasUpdate =
          apkUrl != null &&
          normalizedLatest != currentVersion &&
          normalizedLatest.isNotEmpty;

      return AppUpdateInfo(
        latestVersion: normalizedLatest,
        apkDownloadUrl: apkUrl,
        releaseNotes: body,
        hasUpdate: hasUpdate,
      );
    } catch (_) {
      return const AppUpdateInfo(
        latestVersion: currentVersion,
        apkDownloadUrl: null,
        releaseNotes: 'Unable to reach update server.',
        hasUpdate: false,
      );
    }
  }

  Future<bool> downloadAndInstallApk(String apkUrl) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return false;
    }
    try {
      final ok = await _channel.invokeMethod<bool>('downloadAndInstallApk', {
        'url': apkUrl,
      });
      return ok ?? false;
    } on MissingPluginException {
      return false;
    }
  }
}
