import 'dart:convert';

import 'package:aphya/api/api_client.dart';
import 'package:aphya/api/device_info.dart';
import 'package:aphya/api/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _user = {
  'id': 1,
  'username': 'patient',
  'first_name': 'Awa',
  'last_name': 'Mbemba',
  'role': 'patient',
};

void main() {
  DeviceDescription.debugHeader = '{"name":"Test","os":"","app":"Aphya"}';

  Future<Session> openSession(
    Future<http.Response> Function(http.Request) handler,
  ) async {
    final store = MemoryTokenStore()
      ..values['aphya.access'] = 'old'
      ..values['aphya.refresh'] = 'refresh'
      ..values['aphya.user'] = jsonEncode(_user);
    final session = Session(
      api: ApiClient(httpClient: MockClient(handler), store: store),
    );
    await session.restore();
    return session;
  }

  test('sans réseau, l\'utilisateur reste connecté', () async {
    final session = await openSession(
      (_) async => throw http.ClientException('hors ligne'),
    );
    expect(session.isLoggedIn, isTrue);
    expect(session.api.hasSession, isTrue);
  });

  test('serveur indisponible au renouvellement : session gardée', () async {
    final session = await openSession(
      (r) async => r.url.path.endsWith('token/refresh/')
          ? http.Response('', 502)
          : http.Response('{}', 401),
    );
    expect(session.isLoggedIn, isTrue);
    expect(session.api.hasSession, isTrue);
  });

  test('appareil déconnecté à distance : retour à la connexion', () async {
    final session = await openSession((_) async => http.Response('{}', 401));
    expect(session.isLoggedIn, isFalse);
    expect(session.api.hasSession, isFalse);
  });

  test('l\'appareil est décrit au serveur', () async {
    String? sent;
    await openSession((r) async {
      sent = r.headers['X-Aphya-Device'];
      return http.Response(jsonEncode(_user), 200);
    });
    expect(sent, contains('"name":"Test"'));
  });
}
