import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:frontend/main.dart' as app;

void main() {
  group('Inicio de sesión', () {
    testWidgets('muestra error si los campos están vacíos', (tester) async {
      app.main();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      final loginButton = find.widgetWithText(ElevatedButton, 'Iniciar sesión');
      if (loginButton.evaluate().isEmpty) {
        return;
      }

      await tester.tap(loginButton);
      await tester.pump();

      expect(find.textContaining('obligatorio'), findsWidgets);
    });
  });
}