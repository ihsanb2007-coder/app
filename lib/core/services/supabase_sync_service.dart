import 'dart:convert';

import 'package:http/http.dart' as http;

/// Optional Supabase REST & Edge Function sync adapter.
/// Reads configuration exclusively from compile-time `--dart-define` values;
/// never embeds secrets or service-role keys in source code.
class SupabaseSyncService {
  SupabaseSyncService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  bool get isConfigured => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  Future<Map<String, dynamic>?> validateFocusSession({
    required String accessToken,
    required String sessionId,
    required int actualDurationSeconds,
  }) async {
    if (!isConfigured) return null;
    final uri = Uri.parse('$supabaseUrl/functions/v1/validate-focus-session');
    final resp = await _client.post(
      uri,
      headers: {
        'Authorization': 'Bearer $accessToken',
        'apikey': supabaseAnonKey,
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'session_id': sessionId,
        'actual_duration_seconds': actualDurationSeconds,
      }),
    );
    if (resp.statusCode >= 200 && resp.statusCode < 300) {
      return jsonDecode(resp.body) as Map<String, dynamic>;
    }
    return null;
  }
}
