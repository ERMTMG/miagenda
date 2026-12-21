import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/components/error_window.dart';
import 'package:frontend/components/pill_pagination.dart';

void main() {
  group('PillPagination', () {
    testWidgets('muestra página actual y dispara onNext / onPrevious',
            (tester) async {
          var prevCalls = 0;
          var nextCalls = 0;

          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: PillPagination(
                  currentPage: 0,
                  totalPages: 3,
                  onPrevious: () => prevCalls++,
                  onNext: () => nextCalls++,
                ),
              ),
            ),
          );

          expect(find.text('1 de 3'), findsOneWidget);

          await tester.tap(find.byIcon(Icons.keyboard_double_arrow_left_rounded));
          await tester.pump();
          expect(prevCalls, 0); // En la primera página no debe retroceder

          await tester.tap(find.byIcon(Icons.keyboard_double_arrow_right_rounded));
          await tester.pump();
          expect(nextCalls, 1);
        });
  });

  group('ErrorWindow', () {
    testWidgets('pinta mensaje y ejecuta onBack', (tester) async {
      var backPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: ErrorWindow(
            errorMessage: 'Contraseña incorrecta',
            pictogramId: 0, // Fuerza fallback sin red
            showProfileIcon: false,
            onBack: () => backPressed = true,
          ),
        ),
      );

      expect(find.text('Contraseña incorrecta'), findsOneWidget);
      expect(find.text('Ha ocurrido un error'), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pump();
      expect(backPressed, isTrue);
    });
  });
}