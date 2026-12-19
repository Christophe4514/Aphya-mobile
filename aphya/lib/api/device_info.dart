import 'dart:convert';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

/// Décrit ce téléphone (ou ce navigateur) au serveur, pour la liste
/// « Appareils connectés » : modèle, système, version de l'application.
class DeviceDescription {
  DeviceDescription._();

  static const appVersion = '1.0.0';
  static String? _header;

  /// Fixe la description (tests : le plugin natif n'y répond pas).
  @visibleForTesting
  static set debugHeader(String value) => _header = value;

  /// Valeur de l'en-tête X-Aphya-Device (calculée une seule fois).
  static Future<String> header() async {
    final cached = _header;
    if (cached != null) return cached;
    var name = 'Téléphone';
    var os = '';
    try {
      final info = DeviceInfoPlugin();
      if (kIsWeb) {
        final w = await info.webBrowserInfo;
        final b = w.browserName.name;
        name = 'Navigateur ${b[0].toUpperCase()}${b.substring(1)}';
        os = w.platform ?? '';
      } else if (defaultTargetPlatform == TargetPlatform.android) {
        final a = await info.androidInfo;
        final brand = a.manufacturer.isEmpty
            ? ''
            : '${a.manufacturer[0].toUpperCase()}${a.manufacturer.substring(1)} ';
        name = '$brand${a.model}'.trim();
        os = 'Android ${a.version.release}';
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final i = await info.iosInfo;
        name = i.name.isNotEmpty ? i.name : i.model;
        os = '${i.systemName} ${i.systemVersion}';
      } else {
        os = defaultTargetPlatform.name;
      }
    } catch (_) {
      // Informations indisponibles : le serveur affichera un nom générique.
    }
    return _header = jsonEncode({
      'name': name,
      'os': os,
      'app': 'Aphya $appVersion',
    });
  }
}
