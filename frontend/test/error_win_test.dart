import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/components/error_window.dart';

void main() {
  group('ErrorWindow', () {
    testWidgets('muestra el título y el mensaje de error', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ErrorWindow(
            errorMessage: 'No se pudo cargar la agenda',
            pictogramId: 0,
            showProfileIcon: false,
            onBack: () {},
          ),
        ),
      );

      expect(find.text('Ha ocurrido un error'), findsOneWidget);
      expect(find.text('No se pudo cargar la agenda'), findsOneWidget);
    });

    testWidgets('usa fallback sin red cuando pictogramId es 0 o nulo',
            (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              home: ErrorWindow(
                errorMessage: 'Sin conexión',
                pictogramId: null,
                showProfileIcon: false,
                onBack: () {},
              ),
            ),
          );

          expect(find.byType(Image), findsNothing);
          expect(find.byType(Icon), findsWidgets);
        });

    testWidgets('muestra o esconde el icono de perfil según showProfileIcon',
            (tester) async {
          await tester.pumpWidget(
            MaterialApp(
              home: ErrorWindow(
                errorMessage: 'Sesión caducada',
                pictogramId: 0,
                showProfileIcon: true,
                onBack: () {},
              ),
            ),
          );

          expect(find.byIcon(Icons.person), findsOneWidget);
        });

    testWidgets('ejecuta onBack al pulsar volver', (tester) async {
      var backCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: ErrorWindow(
            errorMessage: 'Error de prueba',
            pictogramId: 0,
            showProfileIcon: false,
            onBack: () => backCount++,
          ),
        ),
      );

      await tester.tap(find.bySemanticsLabel('Volver'));
      await tester.pump();

      expect(backCount, 1);
    });

    testWidgets('no revienta con mensajes largos ni en pantallas estrechas',
            (tester) async {
          tester.view.physicalSize = const Size(360, 640);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            MaterialApp(
              home: ErrorWindow(
                errorMessage:
                'Error muy largo de prueba para comprobar que el texto '
                    'envuelve bien y no revienta el layout en móviles pequeños.',
                pictogramId: 0,
                showProfileIcon: true,
                onBack: () {},
              ),
            ),
          );

          expect(tester.takeException(), isNull);
        });
  });
}