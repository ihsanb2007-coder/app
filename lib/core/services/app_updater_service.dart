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

class AppUpdateProgress {
  const AppUpdateProgress({
    required this.progress,
    required this.downloadedBytes,
    required this.totalBytes,
    required this.status,
  });

  final int progress;
  final int downloadedBytes;
  final int totalBytes;
  final String status;

  String get formattedMb {
    final dlMb = (downloadedBytes / (1024 * 1024)).toStringAsFixed(1);
    if (totalBytes <= 0) return '$dlMb MB';
    final totalMb = (totalBytes / (1024 * 1024)).toStringAsFixed(1);
    return '$dlMb / $totalMb MB';
  }
}

class AppUpdaterService {
  AppUpdaterService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String currentVersion = '1.0.0-b6';
  static const String _latestReleaseApi =
      'https://api.github.com/repos/ihsanb2007-coder/app/releases/latest';
  static const MethodChannel _channel = MethodChannel(
    'com.focushq.app/wellbeing',
  );
  static const EventChannel _progressChannel = EventChannel(
    'com.focushq.app/update_progress',
  );

  Stream<AppUpdateProgress> get progressStream {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const Stream.empty();
    }
    return _progressChannel.receiveBroadcastStream().map((event) {
      final map = Map<String, dynamic>.from(event as Map);
      return AppUpdateProgress(
        progress: (map['progress'] as num?)?.toInt() ?? 0,
        downloadedBytes: (map['downloadedBytes'] as num?)?.toInt() ?? 0,
        totalBytes: (map['totalBytes'] as num?)?.toInt() ?? 0,
        status: (map['status'] as String?) ?? 'downloading',
      );
    });
  }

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
