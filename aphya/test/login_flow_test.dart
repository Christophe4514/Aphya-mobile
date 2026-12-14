import 'package:aphya/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpPhoneApp(
    WidgetTester tester, {
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const AphyaApp());
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('la connexion valide les champs puis ouvre l\'accueil', (
    tester,
  ) async {
    await pumpPhoneApp(tester);

    expect(find.text('Connexion'), findsOneWidget);
    expect(find.text('Sauver du temps, sauver des vies'), findsOneWidget);

    // Champs vides : messages d'erreur, pas de navigation.
    await tapVisible(tester, find.text('Se connecter'));
    expect(find.text('Entrez votre numéro de téléphone'), findsOneWidget);
    expect(find.text('Entrez votre mot de passe'), findsOneWidget);

    // Le numéro est formaté comme sur la maquette.
    await tester.enterText(find.byType(TextFormField).first, '820000000');
    final phoneField = tester.widget<EditableText>(
      find.byType(EditableText).first,
    );
    expect(phoneField.controller.text, '82 000 00 00');

    await tapVisible(tester, find.text('Médecin'));
    await tester.enterText(find.byType(TextFormField).last, 'secret');
    await tapVisible(tester, find.text('Se connecter'));

    expect(find.text('Bonjour, Grâce'), findsOneWidget);
    expect(find.text('Que voulez-vous faire ?'), findsOneWidget);
    expect(find.text('Dr Patrick Kalala'), findsOneWidget);

    await tester.tap(find.text('Trouver'));
    await tester.pumpAndSettle();
    expect(find.text('Bientôt disponible'), findsWidgets);
  });

  testWidgets('les écrans tiennent sur un petit téléphone', (tester) async {
    await pumpPhoneApp(tester, size: const Size(320, 640));
    await tester.enterText(find.byType(TextFormField).first, '820000000');
    await tester.enterText(find.byType(TextFormField).last, 'secret');
    await tapVisible(tester, find.text('Se connecter'));
    expect(find.text('Rappels'), findsOneWidget);
  });
}
