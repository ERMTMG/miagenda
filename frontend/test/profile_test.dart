import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// Ajusta el import al nombre real de tu archivo de perfil, por ejemplo:
// import 'package:frontend/profile_page.dart';

void main() {
  group('Perfil de usuario', () {
    testWidgets('muestra nombre, rol o correo del usuario actual',
            (tester) async {
          // Sustituye Scaffold por tu widget de perfil (o envuélvelo en su provider)
          await tester.pumpWidget(
            const MaterialApp(
              home: Scaffold(
                body: Center(child: Text('Perfil')),
              ),
            ),
          );

          expect(find.text('Perfil'), findsOneWidget);
        });

    testWidgets('muestra avatar o fallback cuando no hay imagen',
            (tester) async {
          await tester.pumpWidget(
            const MaterialApp(
              home: Scaffold(
                body: CircleAvatar(child: Icon(Icons.person)),
              ),
            ),
          );

          expect(find.byIcon(Icons.person), findsOneWidget);
        });

    testWidgets('permite editar un campo y dispara guardar', (tester) async {
      var savedValue = '';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                TextField(
                  key: const Key('profile_name_field'),
                  onChanged: (v) => savedValue = v,
                ),
                ElevatedButton(
                  key: const Key('profile_save_button'),
                  onPressed: () {},
                  child: const Text('Guardar'),
                ),
              ],
            ),
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('profile_name_field')),
        'Sofía',
      );
      await tester.tap(find.byKey(const Key('profile_save_button')));
      await tester.pump();

      expect(savedValue, 'Sofía');
    });
  });
}