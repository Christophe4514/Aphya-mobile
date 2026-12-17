import 'package:flutter/foundation.dart';

/// Adresse du serveur APHYA.
///
/// À fixer à la compilation :
///   flutter run --dart-define=API_BASE_URL=https://api.exemple.cd
/// Sans valeur : localhost pour le web, 10.0.2.2 (la machine hôte) pour l'émulateur Android.
/// En version publiée (release), seule une adresse https:// est acceptée :
/// les données de santé ne circulent jamais en clair.
abstract final class ApiConfig {
  static const String _fromBuild = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_fromBuild.isNotEmpty) return _fromBuild.replaceAll(RegExp(r'/+$'), '');
    if (kIsWeb) return 'http://localhost:8000';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  /// Vrai si la connexion au serveur est chiffrée (HTTPS), si l'on développe,
  /// ou si le serveur est sur la machine elle-même (localhost : rien ne passe sur le réseau).
  static bool get isSecure {
    final uri = Uri.parse(baseUrl);
    return uri.scheme == 'https' ||
        !kReleaseMode ||
        uri.host == 'localhost' ||
        uri.host == '127.0.0.1';
  }

  static Uri uri(String path, [Map<String, String>? query]) {
    final clean = path.startsWith('/') ? path : '/api/mobile/$path';
    return Uri.parse(
      '$baseUrl$clean',
    ).replace(queryParameters: (query == null || query.isEmpty) ? null : query);
  }
}
