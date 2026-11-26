import 'package:flutter/material.dart';
import 'package:frontend/professional/view_class_and_students.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/menu_option_pill.dart';
import '../components/logout_button.dart';

class ProfessionalMenu extends StatefulWidget {
  const ProfessionalMenu({super.key});

  @override
  State<ProfessionalMenu> createState() => _ProfessionalMenuState();
}

class _ProfessionalMenuState extends State<ProfessionalMenu> {
  // Paginación de 3 en 3 clases dentro de la tarjeta "Mis clases"
  int _currentPage = 1;
  final int _itemsPerPage = 3;

  // Datos de ejemplo (sin API todavía)
  final List _mockClasses = [
    {'id': 1, 'className': 'Clase 1', 'studentCount': 8},
    {'id': 2, 'className': 'Clase 2', 'studentCount': 10},
    {'id': 3, 'className': 'Clase 3', 'studentCount': 5},
  ];

  String _formatSpanishDate(DateTime date) {
    const List<String> days = [
      'Lunes',
      'Martes',
      'Miércoles',
      'Jueves',
      'Viernes',
      'Sábado',
      'Domingo',
    ];
    const List<String> months = [
      'Enero',
      'Febrero',
      'Marzo',
      'Abril',
      'Mayo',
      'Junio',
      'Julio',
      'Agosto',
      'Septiembre',
      'Octubre',
      'Noviembre',
      'Diciembre',
    ];

    final String dayName = days[date.weekday - 1];
    final String monthName = months[date.month - 1];
    return '$dayName, ${date.day} de $monthName';
  }

  void _openClassesAndStudents() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ViewClassAndStudentsPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int totalItems = _mockClasses.length;
    final int totalPages =
    totalItems == 0 ? 1 : (totalItems / _itemsPerPage).ceil();
    final int safeCurrentPage = _currentPage.clamp(1, totalPages);
    final int startIndex = (safeCurrentPage - 1) * _itemsPerPage;
    final int endIndex = (startIndex + _itemsPerPage > totalItems)
        ? totalItems
        : startIndex + _itemsPerPage;
    final List visibleClasses =
    totalItems == 0 ? [] : _mockClasses.sublist(startIndex, endIndex);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SeluvisAppBar(title: 'Menú de profesional'),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding:
              const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 12),

                  // 1. FECHA ACTUAL
                  Padding(
                    padding: const EdgeInsets.only(left: 8.0),
                    child: Text(
                      _formatSpanishDate(DateTime.now()),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w400,
                        color: Colors.black87,
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 2. BLOQUE GRIS "Mis clases"
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Cabecera con birrete + "Mis clases"
                        const Row(
                          children: [
                            Icon(
                              Icons.school_outlined,
                              size: 28,
                              color: Colors.black87,
                            ),
                            SizedBox(width: 10),
                            Text(
                              'Mis clases',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w400,
                                color: Colors.black87,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 14),

                        // Fila de 3 tarjetas de clase
                        Row(
                          children: List.generate(3, (slotIndex) {
                            if (slotIndex >= visibleClasses.length) {
                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    left: slotIndex == 0 ? 0 : 5,
                                    right: slotIndex == 2 ? 0 : 5,
                                  ),
                                  child: const SizedBox.shrink(),
                                ),
                              );
                            }

                            final singleClass = visibleClasses[slotIndex];
                            final String className =
                                singleClass['className']?.toString() ?? 'Clase';
                            final int studentCount =
                                singleClass['studentCount'] ?? 0;

                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  left: slotIndex == 0 ? 0 : 5,
                                  right: slotIndex == 2 ? 0 : 5,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 14,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.grey[200],
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        className,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w400,
                                          color: Colors.black87,
                                        ),
                                        textAlign: TextAlign.center,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '$studentCount alumnos',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.black87,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                      const SizedBox(height: 14),
                                      SizedBox(
                                        width: double.infinity,
                                        height: 30,
                                        child: ElevatedButton(
                                          onPressed: _openClassesAndStudents,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                            AppColors.softLilacPill,
                                            foregroundColor: Colors.white,
                                            padding: EdgeInsets.zero,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                              BorderRadius.circular(15),
                                            ),
                                            elevation: 0,
                                          ),
                                          child: const Text(
                                            'Ver clase',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),

                        const SizedBox(height: 16),

                        // Barra inferior de paginación: <<   1 de 1   >>
                        Container(
                          height: 34,
                          margin: const EdgeInsets.symmetric(horizontal: 14),
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: AppColors.softLilacPill,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: safeCurrentPage > 1
                                    ? () => setState(() =>
                                _currentPage = safeCurrentPage - 1)
                                    : null,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    Icons.keyboard_double_arrow_left_rounded,
                                    size: 22,
                                    color: safeCurrentPage > 1
                                        ? Colors.black87
                                        : Colors.black38,
                                  ),
                                ),
                              ),
                              Text(
                                '$safeCurrentPage de $totalPages',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w400,
                                  color: Colors.black87,
                                ),
                              ),
                              InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: safeCurrentPage < totalPages
                                    ? () => setState(() =>
                                _currentPage = safeCurrentPage + 1)
                                    : null,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    Icons.keyboard_double_arrow_right_rounded,
                                    size: 22,
                                    color: safeCurrentPage < totalPages
                                        ? Colors.black87
                                        : Colors.black38,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // 3. Botón "Ver mis alumnos"
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: MenuOptionPill(
                      icon: Icons.people_alt_outlined,
                      label: 'Ver mis alumnos',
                      onTap: _openClassesAndStudents,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 4. Botón "Acceso a agenda"
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: MenuOptionPill(
                      icon: Icons.event_available_outlined,
                      label: 'Acceso a agenda',
                      onTap: () {
                        // TODO: Conectar con la pantalla de agenda del profesional
                      },
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 5. Botón "Pasar lista"
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: MenuOptionPill(
                      icon: Icons.check_box_outlined,
                      label: 'Pasar lista',
                      onTap: () {
                        // TODO: Conectar con la pantalla de pasar lista
                      },
                    ),
                  ),

                  const SizedBox(height: 32),

                  // 6. Botón inferior "Cerrar Sesión"
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.0),
                    child: LogoutButton(),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}