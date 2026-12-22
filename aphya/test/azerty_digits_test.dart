import 'package:aphya/components/auth_widgets.dart';
import 'package:aphya/utils/altgr_input.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Clavier AZERTY : la rangée du haut donne « & é " ' ( … » sans Maj.
Future<void> _azerty(WidgetTester tester, String keys) async {
  const row = {
    '1': ('&', PhysicalKeyboardKey.digit1, LogicalKeyboardKey.digit1),
    '2': ('é', PhysicalKeyboardKey.digit2, LogicalKeyboardKey.keyE),
    '8': ('_', PhysicalKeyboardKey.digit8, LogicalKeyboardKey.digit8),
    '0': ('à', PhysicalKeyboardKey.digit0, LogicalKeyboardKey.keyA),
  };
  for (final k in keys.split('')) {
    final (char, physical, logical) = row[k]!;
    await simulateKeyDownEvent(logical, physicalKey: physical, character: char);
    await simulateKeyUpEvent(logical, physicalKey: physical);
    await tester.pump();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  enableAltGrInput();

  testWidgets('Téléphone : les chiffres s\'écrivent avec un clavier AZERTY', (
    tester,
  ) async {
    final phone = PhoneController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: PhoneField(controller: phone)),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await _azerty(tester, '821000000');
    expect(phone.text, '82 100 00 00');
  });

  testWidgets('Champ texte normal : « é » reste « é »', (tester) async {
    final name = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TextField(controller: name)),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await _azerty(tester, '2');
    expect(name.text, isNot('2'));
  });
}
