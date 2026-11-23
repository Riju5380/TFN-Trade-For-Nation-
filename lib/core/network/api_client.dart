/// Thin HTTP wrapper for talking to the backend described in
/// `FLUTTER_APP_API_GUIDE.md`.
library;

import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'api_config.dart';
import 'api_exception.dart';

/// Sends JSON requests to the backend and turns non-2xx responses into an
/// [ApiException], so repositories don't need to touch `http` directly or
/// re-implement the error-parsing shape from §6 of the API doc.
class ApiClient {
  final http.Client _client;

  /// Constructs an [ApiClient], optionally with a custom [http.Client]
  /// (tests can inject a fake one instead of hitting the network).
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  /// Base headers sent on every request. `Authorization` is added on top of
  /// these when [token] is provided (see [get]/[post]).
  Map<String, String> _headers({String? token, bool hasBody = false}) {
    return {
      'Accept': 'application/json',
      if (hasBody) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  /// Sends a `GET` request to `${ApiConfig.baseUrl}$path` with optional
  /// query parameters, decoding the JSON body on success.
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
    String? token,
  }) async {
    final uri =
        Uri.parse('${ApiConfig.baseUrl}$path').replace(queryParameters: query);
    final response = await _client.get(uri, headers: _headers(token: token));
    return _decode(response);
  }

  /// Sends a `POST` request with a JSON-encoded [body] to
  /// `${ApiConfig.baseUrl}$path`, decoding the JSON response on success.
  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final response = await _client.post(
      uri,
      headers: _headers(token: token, hasBody: true),
      body: body == null ? null : jsonEncode(body),
    );
    return _decode(response);
  }

  /// Sends a `DELETE` request to `${ApiConfig.baseUrl}$path`, decoding the
  /// JSON response on success. Used to cancel a pending paper-trading order
  /// (`DELETE /paper-trading/orders/{id}`), which answers with the updated
  /// order and wallet rather than an empty body.
  Future<Map<String, dynamic>> delete(
    String path, {
    String? token,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final response = await _client.delete(uri, headers: _headers(token: token));
    return _decode(response);
  }

  /// Decodes a JSON response body, throwing [ApiException] for any non-2xx
  /// status using the error shape documented in the API doc's §6.
  Map<String, dynamic> _decode(http.Response response) {
    final decoded = response.body.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    final rawErrors = decoded['errors'] as Map<String, dynamic>?;
    throw ApiException(
      statusCode: response.statusCode,
      message: decoded['message'] as String? ?? 'Something went wrong.',
      fieldErrors: rawErrors == null
          ? {}
          : rawErrors.map((field, messages) =>
              MapEntry(field, List<String>.from(messages as List))),
      retryAfterSeconds: int.tryParse(response.headers['retry-after'] ?? ''),
      body: decoded,
    );
  }
}

/// Provider exposing a shared [ApiClient] instance.
final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());
