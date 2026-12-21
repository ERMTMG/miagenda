import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/select_my_user.dart';

void main() {
  testWidgets('SelectMyUserPage dispara callbacks de Alumno y Otro',
          (tester) async {
        var studentTapped = false;
        var otherTapped = false;

        await tester.pumpWidget(
          MaterialApp(
            home: SelectMyUserPage(
              onStudentTap: () => studentTapped = true,
              onOtherTap: () => otherTapped = true,
            ),
          ),
        );

        expect(find.text('Alumno'), findsOneWidget);
        expect(find.text('Otro'), findsOneWidget);

        await tester.tap(find.text('Alumno'));
        await tester.pump();
        expect(studentTapped, isTrue);

        await tester.tap(find.text('Otro'));
        await tester.pump();
        expect(otherTapped, isTrue);
      });
}