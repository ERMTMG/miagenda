import 'package:flutter/material.dart';

// Colores Sikkens
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); // lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class StudentMenu extends StatefulWidget {
  const StudentMenu({super.key});

  @override
  State<StudentMenu> createState() => _StudentMenuState();
}

class _StudentMenuState extends State<StudentMenu> {
  String _viewType = 'Dia'; // 'Dia' o 'Semana'
  DateTime _currentDate = DateTime(2026, 11, 5);

  // Lista de tareas del alumno
  final List _tasks = [
  {
  'id': 1,
  'title': 'Dibujar',
  'time': '9:30-10:00',
  'completedSteps': 3,
  'totalSteps': 3,
  'isDone': true,
  'icon': Icons.draw,
  },
  {
  'id': 2,
  'title': 'Recoger',
  'time': '11:30-12:00',
  'completedSteps': 3,
  'totalSteps': 3,
  'isDone': true,
  'icon': Icons.shopping_basket,
  },
  {
  'id': 3,
  'title': 'Videojuego',
  'time': '18:30-19:00',
  'completedSteps': 0,
  'totalSteps': 1,
  'isDone': false,
  'icon': Icons.sports_esports,
  },
  ];

  void _toggleTask(int index) {
    setState(() {
      _tasks[index]['isDone'] = !_tasks[index]['isDone'];
      if (_tasks[index]['isDone']) {
        _tasks[index]['completedSteps'] = _tasks[index]['totalSteps'];
      } else {
        _tasks[index]['completedSteps'] = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    int completedCount = _tasks.where((t) => t['isDone'] == true).length;
    int totalTasks = _tasks.length;
    double progress = totalTasks > 0 ? completedCount / totalTasks : 0.0;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const CircleAvatar(
              backgroundColor: ICON_COLORS,
              child: Text('Logo', style: TextStyle(color: Colors.white, fontSize: 10)),
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_outlined, color: Colors.black, size: 36),
            onPressed: () {},
          ),
        ],
        backgroundColor: ICON_COLORS,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 1. Selector de Vista: Día / Semana
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () => setState(() => _viewType = 'Dia'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: _viewType == 'Dia' ? Colors.grey[300] : Colors.grey[200],
                        borderRadius: BorderRadius.circular(20),
                        border: _viewType == 'Dia' ? Border.all(color: Colors.green, width: 2) : null,
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.calendar_view_day, size: 20, color: Colors.black),
                          SizedBox(width: 6),
                          Text('Dia', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  GestureDetector(
                    onTap: () => setState(() => _viewType = 'Semana'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: _viewType == 'Semana' ? Colors.grey[300] : Colors.grey[200],
                        borderRadius: BorderRadius.circular(20),
                        border: _viewType == 'Semana' ? Border.all(color: Colors.green, width: 2) : null,
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.calendar_month, size: 20, color: Colors.black),
                          SizedBox(width: 6),
                          Text('Semana', style: TextStyle(color: Colors.black)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 2. Selector de Fecha con flechas dobles
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.keyboard_double_arrow_left, size: 28),
                    onPressed: () {
                      setState(() {
                        _currentDate = _currentDate.subtract(const Duration(days: 1));
                      });
                    },
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.eco, color: Colors.brown, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Jueves, ${_currentDate.day} de Noviembre',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.keyboard_double_arrow_right, size: 28),
                    onPressed: () {
                      setState(() {
                        _currentDate = _currentDate.add(const Duration(days: 1));
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 3. Texto y Barra de Progreso Verde
              Text(
                'Has completado $completedCount de $totalTasks tareas',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor: Colors.grey[300],
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 24),

              // 4. Lista de Tareas del día
              ...List.generate(_tasks.length, (index) {
                final task = _tasks[index];
                final bool isDone = task['isDone'];

                return Container(
                  margin: const EdgeInsets.only(bottom: 14.0),
                  padding: const EdgeInsets.all(10.0),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: isDone ? Colors.transparent : Colors.green,
                      width: isDone ? 0 : 2,
                    ),
                  ),
                  child: Row(
                    children: [
                      // Hora e Icono Reloj
                      Column(
                        children: [
                          Text(
                            task['time'],
                            style: const TextStyle(fontSize: 10, color: Colors.black87),
                          ),
                          const SizedBox(height: 2),
                          const Icon(Icons.access_time, size: 24, color: Colors.black),
                        ],
                      ),
                      const SizedBox(width: 8),

                      // Pictograma de la tarea en contenedor blanco
                      Container(
                        width: 70,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Icon(task['icon'], size: 36, color: Colors.black87),
                      ),
                      const SizedBox(width: 12),

                      // Nombre de la tarea y recuento de pasos
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              task['title'],
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${task['completedSteps']}/${task['totalSteps']} pasos',
                              style: const TextStyle(fontSize: 12, color: Colors.black54),
                            ),
                          ],
                        ),
                      ),

                      // Botón Check Verde de finalizado
                      GestureDetector(
                        onTap: () => _toggleTask(index),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isDone ? Colors.green : Colors.grey[300],
                            border: Border.all(color: Colors.black, width: 2),
                          ),
                          child: Icon(
                            Icons.check,
                            color: isDone ? Colors.black : Colors.black54,
                            size: 28,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 12),

              // 5. Botón Añadir Tarea Lila
              ElevatedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.add_circle, color: Colors.white, size: 28),
                label: const Text(
                  'Añadir tarea',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ICON_COLORS.withOpacity(0.5),
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  elevation: 0,
                ),
              ),
            ],
          ),
        ),
      ),

      // Pie de página Copyright
      bottomNavigationBar: Container(
        color: Colors.grey[300],
        padding: const EdgeInsets.all(10.0),
        child: const Text(
          '© Copyright Seluvis, 2026',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black87, fontSize: 11),
        ),
      ),
    );
  }
}