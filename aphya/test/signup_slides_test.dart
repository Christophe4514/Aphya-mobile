import 'dart:convert';

import 'package:aphya/api/api_client.dart';
import 'package:aphya/api/cart.dart';
import 'package:aphya/api/device_info.dart';
import 'package:aphya/api/session.dart';
import 'package:aphya/main.dart';
import 'package:aphya/views/auth/code_view.dart';
import 'package:aphya/views/auth/signup_survey.dart';
import 'package:aphya/views/auth/slide_kit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Questionnaire réduit, au format de GET /api/mobile/register/survey/.
const _slides = [
  {
    'id': 'hello',
    'type': 'info',
    'art': 'welcome',
    'title': 'Enchanté, {name} !',
    'button': "C'est parti",
  },
  {
    'id': 'goals',
    'type': 'grid',
    'when': {
      'gender': ['F'],
    },
    'title': 'Que souhaitez-vous ?',
    'options': [
      {'value': 'track', 'label': 'Suivre mes règles', 'icon': 'calendar'},
      {'value': 'weight', 'label': 'Gérer mon poids', 'icon': 'scale'},
    ],
  },
  {
    'id': 'goals',
    'type': 'grid',
    'when': {
      'gender': ['M'],
    },
    'title': 'Vos objectifs (homme)',
    'options': [
      {'value': 'treatment', 'label': 'Mes traitements', 'icon': 'capsule'},
    ],
  },
  {
    'id': 'track_only',
    'type': 'single',
    'when': {
      'goals': ['track'],
    },
    'title': 'Vos règles sont-elles régulières ?',
    'options': [
      {'value': 'yes', 'label': 'Oui'},
      {'value': 'no', 'label': 'Non'},
    ],
  },
  {
    'id': 'conditions',
    'type': 'multi',
    'title': 'Problèmes de santé ?',
    'options': [
      {'value': 'pcos', 'label': 'SOPK'},
      {'value': 'none', 'label': 'Aucun'},
    ],
    'exclusive': ['none'],
  },
];

MockClient fakeServer(
  List<Map<String, dynamic>> registered, {
  bool surveyDown = false,
}) {
  http.Response json(Object body, [int status = 200]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
  return MockClient((request) async {
    final path = request.url.path;
    if (path.endsWith('/register/survey/')) {
      if (surveyDown) throw http.ClientException('hors ligne');
      return json({
        'role': request.url.queryParameters['role'],
        'slides': _slides,
      });
    }
    if (path.endsWith('/register/')) {
      registered.add(jsonDecode(request.body) as Map<String, dynamic>);
      return json({
        'step': 'verify_email',
        'challenge': 'c',
        'email': 'a***@gmail.com',
        'detail': 'Compte créé.',
      }, 201);
    }
    return json({'detail': 'Indisponible dans le test.'}, 503);
  });
}

void main() {
  DeviceDescription.debugHeader = '{"name":"Test","os":"","app":"Aphya"}';

  group('moteur du questionnaire', () {
    test('unless masque la version « vous » pour un proche', () {
      final mine = SurveySlide({
        'id': 'blood_type',
        'type': 'single',
        'title': 'Quel est votre groupe sanguin ?',
        'unless': {
          'for_self': ['child', 'relative'],
        },
      });
      final theirs = SurveySlide({
        'id': 'blood_type',
        'type': 'single',
        'title': 'Quel est son groupe sanguin ?',
        'when': {
          'for_self': ['child', 'relative'],
        },
      });
      expect(surveyVisible(mine, {}, 'F'), isTrue);
      expect(surveyVisible(theirs, {}, 'F'), isFalse);
      expect(surveyVisible(mine, {'for_self': 'child'}, 'F'), isFalse);
      expect(surveyVisible(theirs, {'for_self': 'child'}, 'F'), isTrue);
      expect(surveyVisible(mine, {'for_self': 'self'}, 'F'), isTrue);
    });

    final slides = SurveySlide.parse(_slides);

    test('les conditions suivent le sexe et les réponses', () {
      final woman = slides.where((s) => surveyVisible(s, {}, 'F'));
      expect(woman.map((s) => s.title), contains('Que souhaitez-vous ?'));
      expect(
        woman.map((s) => s.title),
        isNot(contains('Vos objectifs (homme)')),
      );
      final track = slides[3];
      expect(surveyVisible(track, {}, 'F'), isFalse);
      expect(
        surveyVisible(track, {
          'goals': ['weight', 'track'],
        }, 'F'),
        isTrue,
      );
      final star = SurveySlide({
        'id': 'x',
        'type': 'days',
        'when': {
          'last_period': ['*'],
        },
      });
      expect(surveyVisible(star, {}, 'F'), isFalse);
      expect(surveyVisible(star, {'last_period': '2026-12-01'}, 'F'), isTrue);
    });

    test('{name} est remplacé par le prénom', () {
      expect(withName('Bonjour, {name} !', 'Aline'), 'Bonjour, Aline !');
      expect(withName('{name}, passons à la suite', ''), 'Passons à la suite');
    });
  });

  testWidgets('inscription patiente en slides, avec le questionnaire', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // Animations réduites : les illustrations ne flottent pas.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    final registered = <Map<String, dynamic>>[];
    final session = Session(
      api: ApiClient(
        httpClient: fakeServer(registered),
        store: MemoryTokenStore(),
      ),
    );
    await tester.pumpWidget(
      AphyaApp(session: session, cart: Cart(persist: false)),
    );
    await session.restore();
    await tester.pumpAndSettle();

    Future<void> tap(Finder f) async {
      await tester.ensureVisible(f.first);
      await tester.pumpAndSettle();
      await tester.tap(f.first);
      await tester.pumpAndSettle();
    }

    Future<void> type(String text) async {
      await tester.enterText(find.byType(EditableText).first, text);
      await tester.pumpAndSettle();
    }

    await tap(find.text('Créer un compte'));
    expect(find.text('Je suis APHYA'), findsOneWidget);
    await tap(find.text('Commencer'));

    // Confidentialité : « Suivant » attend les deux accords.
    expect(find.text('La confidentialité en priorité'), findsOneWidget);
    await tap(find.text('Suivant'));
    expect(find.text('La confidentialité en priorité'), findsOneWidget);
    await tap(find.text('Tout accepter'));
    await tap(find.text('Suivant'));

    await tap(find.text('Patient'));
    expect(
      find.text(frenchSpacing("Comment souhaitez-vous qu'on vous appelle ?")),
      findsOneWidget,
    );
    await tap(find.text('Suivant'));
    expect(find.text('Champ obligatoire'), findsOneWidget);
    await type('Aline');
    await tap(find.text('Suivant'));
    await type('Kabila');
    await tap(find.text('Suivant'));
    expect(find.text(frenchSpacing('Enchanté, Aline !')), findsOneWidget);
    await tap(find.text("C'est parti"));

    await tap(find.text('Femme'));
    expect(
      find.text(frenchSpacing('Quelle est votre date de naissance ?')),
      findsOneWidget,
    );
    await tap(find.text('Continuer'));

    // Questionnaire adapté : grille « femme », puis question liée au choix.
    expect(find.text(frenchSpacing('Que souhaitez-vous ?')), findsOneWidget);
    expect(find.text('Vos objectifs (homme)'), findsNothing);
    await tap(find.text('Suivre mes règles'));
    await tap(find.text('Suivant'));
    expect(
      find.text(frenchSpacing('Vos règles sont-elles régulières ?')),
      findsOneWidget,
    );
    await tap(find.text('Oui'));

    // Choix exclusif : « Aucun » décoche le reste.
    await tap(find.text('SOPK'));
    await tap(find.text('Aucun'));
    await tap(find.text('Suivant'));

    expect(
      find.text(frenchSpacing('Quel est votre numéro de téléphone ?')),
      findsOneWidget,
    );
    await type('812345678');
    await tap(find.text('Suivant'));
    await type('aline@gmail.com');
    await tap(find.text('Suivant'));
    await tap(find.text('Ignorer')); // ville facultative
    expect(find.text('Choisissez un mot de passe'), findsOneWidget);
    await tester.enterText(find.byType(EditableText).at(0), 'Aline#2026x');
    await tester.enterText(find.byType(EditableText).at(1), 'Aline#2026x');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Créer mon compte'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(registered, hasLength(1));
    final body = registered.single;
    expect(body['first_name'], 'Aline');
    expect(body['last_name'], 'Kabila');
    expect(body['gender'], 'F');
    expect(body['phone'], '+243812345678');
    expect(body['email'], 'aline@gmail.com');
    expect(body['survey'], {
      'goals': ['track'],
      'track_only': 'yes',
      'conditions': ['none'],
    });

    // Écran « Création de votre programme personnel… » puis le code e-mail.
    expect(find.textContaining('programme personnel'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.textContaining('programme personnel'), findsNothing);
    expect(find.byType(CodeView), findsOneWidget);
  });

  testWidgets(
    'sans questionnaire (hors ligne), l\'inscription marche quand même',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      final registered = <Map<String, dynamic>>[];
      final session = Session(
        api: ApiClient(
          httpClient: fakeServer(registered, surveyDown: true),
          store: MemoryTokenStore(),
        ),
      );
      await tester.pumpWidget(
        AphyaApp(session: session, cart: Cart(persist: false)),
      );
      await session.restore();
      await tester.pumpAndSettle();

      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f.first);
        await tester.pumpAndSettle();
        await tester.tap(f.first);
        await tester.pumpAndSettle();
      }

      Future<void> type(String text) async {
        await tester.enterText(find.byType(EditableText).first, text);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Créer un compte'));
      await tap(find.text('Commencer'));
      await tap(find.text('Tout accepter'));
      await tap(find.text('Suivant'));
      await tap(find.text('Patient'));
      await type('Paul');
      await tap(find.text('Suivant'));
      await type('Mbuyi');
      await tap(find.text('Suivant'));
      // Message d'accueil local, puis directement les coordonnées.
      expect(find.textContaining('Paul'), findsOneWidget);
      await tap(find.text("C'est parti"));
      await tap(find.text('Homme'));
      await tap(find.text('Continuer'));
      expect(
        find.text(frenchSpacing('Quel est votre numéro de téléphone ?')),
        findsOneWidget,
      );
      await type('812345678');
      await tap(find.text('Suivant'));
      await type('paul@gmail.com');
      await tap(find.text('Suivant'));
      await tap(find.text('Ignorer'));
      await tester.enterText(find.byType(EditableText).at(0), 'Paul#2026xy');
      await tester.enterText(find.byType(EditableText).at(1), 'Paul#2026xy');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Créer mon compte'));
      await tester.pumpAndSettle();

      expect(registered.single['gender'], 'M');
      expect(registered.single['survey'], isEmpty);
      expect(find.byType(CodeView), findsOneWidget);
    },
  );
}
