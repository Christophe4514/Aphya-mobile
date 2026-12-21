import 'dart:async';
import 'dart:convert';

import 'package:aphya/api/api_client.dart';
import 'package:aphya/api/cart.dart';
import 'package:aphya/api/device_info.dart';
import 'package:aphya/api/session.dart';
import 'package:aphya/components/sos_sheet.dart';
import 'package:aphya/main.dart';
import 'package:aphya/utils/app_theme.dart';
import 'package:aphya/utils/responsive.dart';
import 'package:aphya/views/auth/login_view.dart';
import 'package:aphya/views/orders/cart_view.dart';
import 'package:aphya/views/orders/pay_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:responsive_framework/responsive_framework.dart';

/// Commande, paiement, Pass santé et déconnexion : les cas où une erreur
/// coûterait de l'argent au patient ou le mettrait en danger.
const _pharmacy = {
  'id': 2,
  'name': 'Pharmacie du Centre',
  'address': '',
  'status': 'Ouverte',
  'is_open': true,
};

Map<String, dynamic> _order({bool payable = true}) => {
  'id': 12,
  'status': 'reserved',
  'status_label': 'Réservé',
  'total': 6000.0,
  'total_label': '6 000 CDF',
  'date': '21/12/2026 10:00',
  'pharmacy': 'Pharmacie du Centre',
  'count': 2,
  'summary': 'Doliprane ×2',
  'items': [
    {'id': 1, 'name': 'Doliprane', 'quantity': 2, 'total': '6 000 CDF'},
  ],
  'paper_needed': false,
  'paid_at': '',
  'payment': '',
  'cancel_reason': '',
  'pharmacy_info': _pharmacy,
  'can_cancel': true,
  'timeline': const [],
  'payment_help': 'À payer au retrait.',
  'pay_to': [
    if (payable)
      {'provider': 'M-Pesa', 'number': '0810000099', 'holder': 'Centre'},
  ],
  'operators': [
    {'value': 'mpesa', 'label': 'M-Pesa'},
  ],
};

Map<String, dynamic> _cartReply(num price) => {
  'groups': [
    {
      'pharmacy': _pharmacy,
      'pay_to': [
        {'provider': 'M-Pesa', 'number': '0810000099', 'holder': 'Centre'},
      ],
      'lines': [
        {'stock_id': 1, 'quantity': 2, 'max': 10, 'price': price},
      ],
    },
  ],
  'missing': const [],
};

http.Response _json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, dynamic> _user(String role, {String phone = '+33612345678'}) => {
  'id': 1,
  'username': 'u',
  'first_name': 'Awa',
  'role': role,
  'is_approved': true,
  'phone': phone,
};

typedef _Handler = FutureOr<http.Response?> Function(String path, http.Request);

Future<(Session, MemoryTokenStore)> _open(
  _Handler handler, {
  String role = 'patient',
  MemoryTokenStore? store,
}) async {
  final box = store ?? MemoryTokenStore();
  box.values.putIfAbsent('aphya.access', () => 'a1');
  box.values.putIfAbsent('aphya.refresh', () => 'r1');
  final session = Session(
    api: ApiClient(
      store: box,
      httpClient: MockClient((r) async {
        final path = r.url.path.replaceFirst('/api/mobile/', '');
        return await handler(path, r) ??
            (path == 'me/' ? _json(_user(role)) : _json({}, 404));
      }),
    ),
  );
  await session.restore();
  return (session, box);
}

Widget _host(Session s, Cart cart, Widget child) => SessionScope(
  session: s,
  child: CartScope(
    cart: cart,
    child: MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('fr'),
      supportedLocales: const [Locale('fr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (_, w) => ResponsiveBreakpoints.builder(
        breakpoints: AppResponsive.breakpoints,
        child: w!,
      ),
      home: child,
    ),
  ),
);

Cart _cart({num price = 1000}) => Cart(persist: false)
  ..add(
    CartLine(
      stockId: 1,
      name: 'Doliprane',
      price: price,
      pharmacyId: 2,
      pharmacy: 'Pharmacie du Centre',
      quantity: 2,
      max: 10,
    ),
  );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 150));
  }
}

void _bigScreen(WidgetTester t) {
  t.view.physicalSize = const Size(480, 2600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void main() {
  DeviceDescription.debugHeader = '{}';

  group('panier', () {
    test('le serveur met à jour le prix', () {
      final cart = _cart()..syncFrom(_cartReply(3000));
      expect(cart.lines.single.price, 3000);
      expect((cart.payload(2)['lines'] as List).single['shown_price'], 3000);
    });

    test('la clé reste la même tant que le contenu ne change pas', () {
      final cart = _cart();
      final key = cart.orderKey(2);
      expect(key, matches(RegExp(r'^[0-9a-f]{32}$')));
      cart.syncFrom(_cartReply(3000)); // prix seul : même commande
      expect(cart.orderKey(2), key);
      cart.setQuantity(1, 3);
      final changed = cart.orderKey(2);
      expect(changed, isNot(key));
      cart.removePharmacy(2);
      cart.add(_cart().lines.single..quantity = 3);
      expect(cart.orderKey(2), isNot(changed));
    });

    testWidgets('sans réponse, le nouvel essai porte la même clé', (t) async {
      _bigScreen(t);
      final keys = <String>[];
      final (session, _) = await _open((path, r) {
        if (path == 'patient/cart/') return _json(_cartReply(3000));
        if (path == 'patient/orders/12/') return _json(_order());
        if (path == 'patient/orders/') {
          keys.add(jsonDecode(r.body)['client_key'] as String);
          if (keys.length == 1) throw http.ClientException('coupure');
          return _json({'detail': 'ok', 'order': _order()});
        }
        return null;
      });
      await t.pumpWidget(_host(session, _cart(), const CartView()));
      await _settle(t);
      await t.tap(find.text('Réserver'));
      await _settle(t);
      expect(keys, hasLength(2));
      expect(keys.toSet(), hasLength(1));
      expect(find.text('Commande #12'), findsOneWidget);
    });

    testWidgets('prix changé : nouveau total affiché, rien n\'est commandé', (
      t,
    ) async {
      _bigScreen(t);
      var price = 1000;
      final (session, _) = await _open((path, r) {
        if (path == 'patient/cart/') return _json(_cartReply(price));
        if (path == 'patient/orders/') {
          price = 3000;
          return _json({
            'detail': 'Le prix a changé : Doliprane.',
            'price_changed': true,
          }, 409);
        }
        return null;
      });
      await t.pumpWidget(_host(session, _cart(), const CartView()));
      await _settle(t);
      await t.tap(find.text('Réserver'));
      await _settle(t);
      expect(find.textContaining('Le prix a changé'), findsOneWidget);
      expect(find.text('3 000 F / boîte'), findsOneWidget);
    });
  });

  group('acheter', () {
    testWidgets('réservé avant de payer ; un refus garde la saisie', (t) async {
      _bigScreen(t);
      final calls = <String>[];
      var refuse = true;
      final (session, _) = await _open((path, r) {
        if (path == 'patient/cart/') return _json(_cartReply(3000));
        if (path == 'patient/orders/12/') return _json(_order());
        if (path == 'patient/orders/') {
          calls.add('réserver');
          expect(jsonDecode(r.body), isNot(contains('mode')));
          return _json({'detail': 'ok', 'order': _order()}, 201);
        }
        if (path == 'patient/orders/12/pay/') {
          calls.add('payer');
          return refuse
              ? _json({'detail': 'Référence déjà enregistrée.'}, 400)
              : _json({'detail': 'ok', 'order': _order(payable: false)});
        }
        return null;
      });
      await t.pumpWidget(_host(session, _cart(), const CartView()));
      await _settle(t);
      await t.tap(find.text('Acheter'));
      await _settle(t);
      // Aucun numéro de paiement avant l'accord du serveur.
      expect(find.text('0810000099'), findsNothing);
      await t.tap(find.text('Continuer'));
      await _settle(t);
      expect(calls, ['réserver']);
      expect(find.text('0810000099'), findsOneWidget);
      expect(find.text('1. Envoyez 6 000 F à :'), findsOneWidget);

      final fields = find.byType(TextFormField);
      // Le numéro étranger du profil n'est pas proposé.
      expect(t.widget<TextFormField>(fields.first).controller!.text, isEmpty);
      await t.enterText(fields.first, '0812345678');
      await t.enterText(fields.last, 'mp 123');
      await t.pump();
      await t.tap(find.text("J'ai payé, valider l'achat"));
      await _settle(t);
      expect(find.text('Référence déjà enregistrée.'), findsOneWidget);
      expect(find.text('mp 123'), findsOneWidget);

      refuse = false;
      await t.tap(find.text("J'ai payé, valider l'achat"));
      await _settle(t);
      expect(calls, ['réserver', 'payer', 'payer']);
      expect(find.text("J'ai payé, valider l'achat"), findsNothing);
    });

    testWidgets('refus du serveur : aucun paiement demandé', (t) async {
      _bigScreen(t);
      final (session, _) = await _open((path, r) {
        if (path == 'patient/cart/') return _json(_cartReply(3000));
        if (path == 'patient/orders/') {
          return _json({'detail': "Un produit n'est plus disponible."}, 400);
        }
        return null;
      });
      await t.pumpWidget(_host(session, _cart(), const CartView()));
      await _settle(t);
      await t.tap(find.text('Acheter'));
      await _settle(t);
      await t.tap(find.text('Continuer'));
      await _settle(t);
      expect(find.text("Un produit n'est plus disponible."), findsOneWidget);
      expect(find.text('0810000099'), findsNothing);
    });

    test('numéros acceptés pour le Mobile Money', () {
      for (final ok in ['0812345678', '+243 812 345 678', '99-123-45-67']) {
        expect(isCongoleseMobile(ok), isTrue, reason: ok);
      }
      for (final ko in ['', '+33612345678', '081234567', '0712345678']) {
        expect(isCongoleseMobile(ko), isFalse, reason: ko);
      }
    });
  });

  group('Pass santé', () {
    const pass = {
      'emergency': {
        'blood_type': 'O+',
        'allergies': ['Pénicilline'],
        'contact': 'Paul',
        'phone': '0810000001',
      },
    };

    Future<void> openSheet(WidgetTester t, Session s) async {
      _bigScreen(t);
      await t.pumpWidget(
        _host(
          s,
          Cart(persist: false),
          Builder(
            builder: (c) => TextButton(
              onPressed: () => showSosSheet(c),
              child: const Text('sos'),
            ),
          ),
        ),
      );
      await t.tap(find.text('sos'));
      await _settle(t);
    }

    testWidgets('hors ligne : la version enregistrée s\'affiche', (t) async {
      var offline = false;
      // Le Pass santé est enregistré dès l'ouverture de l'application.
      final (session, store) = await _open((path, r) {
        if (offline) throw http.ClientException('hors ligne');
        return path == 'patient/dossier/' ? _json(pass) : null;
      });
      await t.pump();
      expect(store.values['aphya.pass_sante'], contains('Pénicilline'));
      offline = true;
      await openSheet(t, session);
      expect(find.text('Pénicilline'), findsOneWidget);
      expect(find.text('O+'), findsOneWidget);
      expect(find.textContaining('Pas de connexion'), findsOneWidget);
    });

    testWidgets('hors ligne sans version enregistrée : dit clairement', (
      t,
    ) async {
      final (session, _) = await _open((path, r) {
        if (path == 'patient/dossier/') throw http.ClientException('x');
        return null;
      });
      await openSheet(t, session);
      expect(find.text('Pass santé indisponible'), findsOneWidget);
      expect(find.text('Ajouter mes allergies'), findsNothing);
    });

    test('effacé à la déconnexion, jamais montré à un autre compte', () async {
      final (session, store) = await _open(
        (path, r) => path == 'patient/dossier/' ? _json(pass) : null,
      );
      await pumpEventQueue();
      expect(await session.savedPass(), isNotNull);
      store.values['aphya.pass_sante'] = store.values['aphya.pass_sante']!
          .replaceFirst('"owner":1', '"owner":99');
      expect(await session.savedPass(), isNull);
      await session.logout();
      expect(store.values, isEmpty);
    });
  });

  group('déconnexion', () {
    test('le serveur reçoit le jeton renouvelé', () async {
      final sent = <String>[];
      var expired = false;
      final (session, _) = await _open((path, r) {
        if (path == 'token/refresh/') {
          return _json({'access': 'a2', 'refresh': 'r2'});
        }
        if (path == 'logout/') {
          sent.add(jsonDecode(r.body)['refresh'] as String);
          return expired && r.headers['Authorization'] != 'Bearer a2'
              ? _json({}, 401)
              : _json({});
        }
        return null;
      });
      expired = true;
      await session.logout();
      expect(sent, ['r1', 'r2']);
      expect(session.isLoggedIn, isFalse);
    });

    for (final role in ['doctor', 'pharmacy', 'blood_bank', 'emergency']) {
      testWidgets('$role : retour à la connexion sans erreur', (t) async {
        _bigScreen(t);
        final (session, _) = await _open(
          (path, r) => switch (path) {
            'pro/home/' => _json({
              'name': 'Pro',
              'is_approved': true,
              'stats': const [],
              'items': const [],
              'items_title': 'Dernières demandes',
            }),
            'logout/' => _json({}),
            _ => null,
          },
          role: role,
        );
        await t.pumpWidget(
          AphyaApp(session: session, cart: Cart(persist: false)),
        );
        await t.pump(const Duration(seconds: 2));
        await _settle(t);
        await session.logout();
        await _settle(t);
        expect(t.takeException(), isNull);
        expect(find.byType(LoginView), findsOneWidget);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 25));
      });
    }
  });
}
