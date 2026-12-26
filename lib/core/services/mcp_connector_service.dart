import 'dart:convert';

import 'package:http/http.dart' as http;

/// Lightweight Model Context Protocol (MCP) JSON-RPC client for connecting
/// external tools, calendars, and productivity servers to FOCUS HQ.
class McpConnectorService {
  McpConnectorService({http.Client? client})
    : _client = client ?? http.Client();

  final http.Client _client;

  Future<({bool ok, String message})> testMcpEndpoint(
    String endpointUrl,
  ) async {
    final trimmed = endpointUrl.trim();
    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      return (ok: false, message: 'URL must start with http:// or https://');
    }
    try {
      final resp = await _client
          .post(
            Uri.parse(trimmed),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'jsonrpc': '2.0',
              'id': 1,
              'method': 'tools/list',
              'params': {},
            }),
          )
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return (ok: true, message: 'Connected (HTTP ${resp.statusCode})');
      }
      return (ok: false, message: 'Server returned HTTP ${resp.statusCode}');
    } catch (e) {
      return (ok: false, message: 'Connection failed: $e');
    }
  }
}
