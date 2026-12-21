import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/professional/absence_item.dart';

void main() {
  group('AbsenceItem', () {
    test('formatea correctamente fecha SQL, legible y etiqueta', () {
      final item = AbsenceItem(
        id: 'abs-1',
        date: DateTime(2026, 3, 5),
        classId: 12,
        className: '1º ESO A',
        reason: 'Cita médica',
      );

      expect(item.sqlDate, '2026-03-05');
      expect(item.formattedDate, '05/03/2026');
      expect(item.absenceDateLabel, 'Falta del dia\n05/03/2026');
    });

    test('fromJson resuelve campos alternativos y fallbacks', () {
      final item = AbsenceItem.fromJson({
        'miss_date': '2026-09-24',
        'class_id': '7',
        'reason': null,
      });

      expect(item.classId, 7);
      expect(item.className, 'Clase 7');
      expect(item.sqlDate, '2026-09-24');
      expect(item.id, '7_2026-9-24');
    });

    test('toJson y copyWith conservan y actualizan campos', () {
      final original = AbsenceItem(
        id: '1',
        date: DateTime(2026, 1, 10),
        classId: 3,
        className: 'Aula TEA',
      );

      final copia = original.copyWith(className: 'Aula Enlace', reason: 'Fiebre');
      final json = copia.toJson();

      expect(copia.id, '1');
      expect(copia.className, 'Aula Enlace');
      expect(json['classId'], 3);
      expect(json['reason'], 'Fiebre');
    });
  });
}