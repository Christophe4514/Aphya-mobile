import 'package:flutter/widgets.dart';

import '../models/app_user.dart';
import '../models/user_role.dart';
import 'api_client.dart';

/// Utilisateur connecté, partagé par toute l'application.
class Session extends ChangeNotifier {
  Session({ApiClient? api}) : api = api ?? ApiClient() {
    this.api.onSessionExpired = () {
      _user = null;
      notifyListeners();
    };
  }

  final ApiClient api;
  AppUser? _user;
  bool _restoring = true;

  AppUser? get user => _user;
  bool get isRestoring => _restoring;
  bool get isLoggedIn => _user != null;

  /// Reprend la session enregistrée sur le téléphone, si elle est encore valable.
  Future<void> restore() async {
    try {
      await api.loadTokens();
      if (api.hasSession) {
        _user = AppUser.fromJson(await api.get('me/'));
      }
    } on ApiException {
      _user = null;
    } finally {
      _restoring = false;
      notifyListeners();
    }
  }

  Future<void> login({
    required String identifier,
    required String password,
    required UserRole role,
  }) async {
    final data = await api.post('login/', {
      'identifier': identifier,
      'password': password,
      'role': role.code,
    });
    await api.saveTokens(data['access'] as String, data['refresh'] as String);
    _user = AppUser.fromJson(data['user'] as Map<String, dynamic>);
    notifyListeners();
  }

  Future<void> logout() async {
    await api.clearTokens();
    _user = null;
    notifyListeners();
  }
}

/// Accès à la session depuis n'importe quel écran.
class SessionScope extends InheritedNotifier<Session> {
  const SessionScope({
    super.key,
    required Session session,
    required super.child,
  }) : super(notifier: session);

  static Session of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SessionScope>()!.notifier!;

  static Session read(BuildContext context) =>
      (context.getElementForInheritedWidgetOfExactType<SessionScope>()!.widget
              as SessionScope)
          .notifier!;
}
