import 'dart:async';
import 'dart:convert';
import 'dart:io';

class ApiException implements Exception {
  const ApiException(this.code, {this.status});
  final String code;
  final int? status;

  @override
  String toString() => 'ApiException($code, $status)';
}

/// Session credentials are intentionally memory-only until secure storage
/// and refresh rotation are integrated in S08.2.
class SessionTokens {
  String? accessToken;
  String? refreshToken;

  void clear() {
    accessToken = null;
    refreshToken = null;
  }
}

class ApiResponse {
  const ApiResponse(this.status, this.body);
  final int status;
  final String body;
}

typedef ApiTransport = Future<ApiResponse> Function(
    String method, Uri uri, Map<String, String> headers, String? body);

class ApiClient {
  ApiClient({
    required String baseUrl,
    required this.tokens,
    ApiTransport? transport,
    this.timeout = const Duration(seconds: 15),
  }) : base = _validateBase(baseUrl),
       _transport = transport {
    if (timeout <= Duration.zero) {
      throw ArgumentError('Timeout must be positive');
    }
  }

  factory ApiClient.configured({required SessionTokens tokens}) => ApiClient(
    baseUrl: const String.fromEnvironment('ENGFUN_API_BASE_URL'),
    tokens: tokens,
  );

  final Uri base;
  final SessionTokens tokens;
  final Duration timeout;
  final ApiTransport? _transport;

  static Uri _validateBase(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty ||
        uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      throw ArgumentError('Configure an HTTPS API origin');
    }
    return uri;
  }

  Future<Object?> request(String method, List<String> segments, {
    Map<String, String>? query,
    Object? body,
    bool authenticated = true,
  }) async {
    if (segments.isEmpty || segments.any((s) =>
        s.isEmpty || s == '.' || s == '..' || s.contains('/') ||
        s.contains('\\'))) {
      throw ArgumentError('Invalid API path');
    }
    final uri = base.replace(
      pathSegments: ['api', 'v1', ...segments], queryParameters: query,
    );
    final headers = <String, String>{'Accept': 'application/json'};
    if (authenticated) {
      final token = tokens.accessToken;
      if (token == null || token.isEmpty) {
        throw const ApiException('authentication_required');
      }
      headers['Authorization'] = 'Bearer $token';
    }
    final encoded = body == null ? null : jsonEncode(body);
    if (encoded != null) headers['Content-Type'] = 'application/json';
    try {
      final response = await (_transport ?? _send)(
        method, uri, headers, encoded,
      ).timeout(timeout);
      if (response.status < 200 || response.status >= 300) {
        throw ApiException(
          response.status == 401 ? 'unauthorized' : 'http_error',
          status: response.status,
        );
      }
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    } on TimeoutException {
      throw const ApiException('timeout');
    } on FormatException {
      throw const ApiException('invalid_response');
    } on IOException {
      throw const ApiException('network_error');
    }
  }

  Future<ApiResponse> _send(String method, Uri uri,
      Map<String, String> headers, String? body) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      return await (() async {
        final request = await client.openUrl(method, uri);
        request.followRedirects = false;
        headers.forEach(request.headers.set);
        if (body != null) request.add(utf8.encode(body));
        final response = await request.close();
        final bytes = <int>[];
        await for (final chunk in response) {
          bytes.addAll(chunk);
          if (bytes.length > 4 * 1024 * 1024) {
            throw const ApiException('response_too_large');
          }
        }
        return ApiResponse(response.statusCode, utf8.decode(bytes));
      })().timeout(timeout);
    } finally {
      client.close(force: true);
    }
  }
}
