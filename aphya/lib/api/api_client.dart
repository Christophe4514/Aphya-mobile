import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_config.dart';

/// Erreur lisible par l'utilisateur, renvoyée par le serveur ou le réseau.
class ApiException implements Exception {
  ApiException(this.message, {this.status});

  final String message;
  final int? status;

  bool get isUnauthorized => status == 401;

  @override
  String toString() => message;
}

/// Client HTTP de l'API mobile : jetons JWT, renouvellement automatique, erreurs en français.
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 20),
  }) : _http = httpClient ?? http.Client();

  static const _accessKey = 'aphya.access';
  static const _refreshKey = 'aphya.refresh';

  final http.Client _http;
  final Duration timeout;
  String? _access;
  String? _refresh;

  /// Appelé quand la session ne peut plus être renouvelée.
  void Function()? onSessionExpired;

  bool get hasSession => _refresh != null;

  Future<void> loadTokens() async {
    final prefs = await SharedPreferences.getInstance();
    _access = prefs.getString(_accessKey);
    _refresh = prefs.getString(_refreshKey);
  }

  Future<void> saveTokens(String access, String refresh) async {
    _access = access;
    _refresh = refresh;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accessKey, access);
    await prefs.setString(_refreshKey, refresh);
  }

  Future<void> clearTokens() async {
    _access = null;
    _refresh = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_accessKey);
    await prefs.remove(_refreshKey);
  }

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) =>
      _send('GET', path, query: query);

  Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? body,
  ]) => _send('POST', path, body: body);

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    bool retried = false,
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (_access != null) 'Authorization': 'Bearer $_access',
    };
    final uri = ApiConfig.uri(path, query);
    http.Response res;
    try {
      res = method == 'GET'
          ? await _http.get(uri, headers: headers).timeout(timeout)
          : await _http
                .post(uri, headers: headers, body: jsonEncode(body ?? {}))
                .timeout(timeout);
    } on TimeoutException {
      throw ApiException('Le serveur met trop de temps à répondre. Réessayez.');
    } catch (_) {
      throw ApiException('Connexion impossible. Vérifiez votre réseau.');
    }

    if (res.statusCode == 401 &&
        !retried &&
        _refresh != null &&
        !path.contains('login')) {
      if (await _renew()) {
        return _send(method, path, query: query, body: body, retried: true);
      }
      await clearTokens();
      onSessionExpired?.call();
      throw ApiException(
        'Votre session a expiré. Reconnectez-vous.',
        status: 401,
      );
    }

    final data = _decode(res);
    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    final detail = data['detail'];
    throw ApiException(
      detail is String && detail.isNotEmpty
          ? detail
          : 'Une erreur est survenue (${res.statusCode}).',
      status: res.statusCode,
    );
  }

  Future<bool> _renew() async {
    try {
      final res = await _http
          .post(
            ApiConfig.uri('token/refresh/'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'refresh': _refresh}),
          )
          .timeout(timeout);
      if (res.statusCode != 200) return false;
      final data = _decode(res);
      await saveTokens(
        data['access'] as String,
        (data['refresh'] as String?) ?? _refresh!,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic> _decode(http.Response res) {
    if (res.body.isEmpty) return {};
    try {
      final value = jsonDecode(utf8.decode(res.bodyBytes));
      return value is Map<String, dynamic> ? value : {'items': value};
    } catch (_) {
      return {};
    }
  }
}
