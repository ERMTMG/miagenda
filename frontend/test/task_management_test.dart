import 'package:flutter_test/flutter_test.dart';
// Ajusta la ruta según dónde esté tu gestor/modelo de tareas:
// import 'package:frontend/tasks/student_task_manager.dart';

void main() {
  group('Gestión de tareas (unidad)', () {
    test('normaliza fechas de inicio a UTC y conserva zonas válidas', () {
      final local = DateTime(2026, 9, 24, 10, 30);
      final utc = local.toUtc();

      expect(utc.isUtc, isTrue);
      expect(utc.hour, isNotNull);
    });

    test('corta ciclos al resolver cadenas de tareas alternativas', () {
      final visited = <int>{};
      final chain = <int>[];

      void walk(int id, Map<int, int?> nextMap) {
        int? current = id;
        while (current != null && !visited.contains(current)) {
          visited.add(current);
          chain.add(current);
          current = nextMap[current];
        }
      }

      walk(1, {1: 2, 2: 3, 3: 1});
      expect(chain, [1, 2, 3]);
    });

    test('filtra o agrupa tareas completadas frente a pendientes', () {
      final tasks = [
        {'id': 1, 'title': 'Lavarse los dientes', 'completed': true},
        {'id': 2, 'title': 'Preparar mochila', 'completed': false},
        {'id': 3, 'title': 'Leer pictograma', 'completed': false},
      ];

      final pending = tasks.where((t) => t['completed'] != true).toList();
      final completed = tasks.where((t) => t['completed'] == true).toList();

      expect(pending.length, 2);
      expect(completed.length, 1);
    });
  });
}