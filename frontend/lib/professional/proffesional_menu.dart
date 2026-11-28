import 'package:flutter/material.dart';
import '../api/class_service.dart';
import '../components/custom_app_bar.dart';
import '../components/user_accesibility_info.dart';
import 'class_info.dart';
import 'view_students.dart'; // Ajusta la ruta si lo tienes en otra carpeta

class ProfessionalMenu extends StatefulWidget {
  final ValueChanged? onViewClassTap;
  final VoidCallback? onViewStudentsTap;
  final VoidCallback? onScheduleAccessTap;

  const ProfessionalMenu({
    super.key,
    this.onViewClassTap,
    this.onViewStudentsTap,
    this.onScheduleAccessTap,
  });

  @override
  State<ProfessionalMenu> createState() => _ProfessionalMenuState();
}

class _ProfessionalMenuState extends State<ProfessionalMenu> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final ClassService _classService = ClassService();

  List _classes = [];
  bool _isLoading = true;
  int _currentPage = 1; // 1-indexed para coincidir con ClassService.getClasses
  int _totalPages = 1;
  static const int _itemsPerPage = 3;

  static final List _mockClasses = [
    {
      'id': 101,
      'name': '1º ESO A',
      'course': '1º ESO A',
      'studentsCount': 8,
    },
    {
      'id': 102,
      'name': '2º ESO B',
      'course': '2º ESO B',
      'studentsCount': 6,
    },
    {
      'id': 103,
      'name': 'Aula PT',
      'course': 'Aula PT',
      'studentsCount': 5,
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadClasses(page: 1);
  }

  Future<void> _loadClasses({required int page}) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final rawClasses = await _classService.getClasses(
        page,
        pageSize: _itemsPerPage,
      );

      final List enrichedClasses = await Future.wait(
        rawClasses.map((item) async {
          final Map<String, dynamic> classMap =
          Map<String, dynamic>.from(item as Map);

          final int? classId = (classMap['id'] as num?)?.toInt();

          if (classMap['studentsCount'] == null &&
              classMap['membersCount'] == null &&
              classId != null) {
            final members = await _classService.getMiembrosClase(classId);
            classMap['studentsCount'] = members.length;
          } else {
            classMap['studentsCount'] =
                classMap['studentsCount'] ?? classMap['membersCount'] ?? 0;
          }

          return classMap;
        }),
      );

      if (!mounted) return;
      setState(() {
        if (enrichedClasses.isNotEmpty) {
          _classes = enrichedClasses;
          _currentPage = page;
          _totalPages =
          _classService.totalPages > 0 ? _classService.totalPages : 1;
        } else {
          // Clases de prueba para poder entrar cuando no hay clases en la API
          _classes = _mockClasses
              .map((c) => Map<String, dynamic>.from(c as Map))
              .toList();
          _currentPage = 1;
          _totalPages = 1;
        }
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _classes = _mockClasses
            .map((c) => Map<String, dynamic>.from(c as Map))
            .toList();
        _currentPage = 1;
        _totalPages = 1;
        _isLoading = false;
      });
    }
  }

  void _openClassInfo(Map<String, dynamic> classItem) {
    final Map<String, dynamic> safeClassData =
    Map<String, dynamic>.from(classItem);

    if (widget.onViewClassTap != null) {
      widget.onViewClassTap!(safeClassData);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ClassInfoPage(classData: safeClassData),
      ),
    );
  }

  void _openViewStudents() {
    if (widget.onViewStudentsTap != null) {
      widget.onViewStudentsTap!();
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ViewStudentsPage(),
      ),
    );
  }

  String _formattedCurrentDate() {
    final now = DateTime.now();
    const weekdays = [
      'Lunes',
      'Martes',
      'Miércoles',
      'Jueves',
      'Viernes',
      'Sábado',
      'Domingo',
    ];
    const months = [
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
    final weekday = weekdays[now.weekday - 1];
    final month = months[now.month - 1];
    return '$weekday, ${now.day} de $month';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color textCol = _accessibilityInfo.textColor;
        final Color softPill = _accessibilityInfo.softPillColor;
        final Color outerCardBg = _accessibilityInfo.isDarkMode
            ? _accessibilityInfo.cardColor
            : const Color(0xFFDADADA);
        final Color innerCardBg = _accessibilityInfo.isDarkMode
            ? const Color(0xFF38333B)
            : const Color(0xFFECECEC);
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.25);

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Menú de profesional',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding:
              const EdgeInsets.symmetric(horizontal: 18.0, vertical: 18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 6),

                  // 1. FECHA ACTUAL ARRIBA A LA IZQUIERDA
                  Padding(
                    padding: const EdgeInsets.only(left: 10.0),
                    child: Text(
                      _formattedCurrentDate(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w400,
                        color: textCol,
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 2. BLOQUE PRINCIPAL "Mis clases" + TARJETAS + PAGINACIÓN
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
                    decoration: BoxDecoration(
                      color: outerCardBg,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Cabecera con birrete + "Mis clases"
                        Row(
                          children: [
                            Icon(
                              Icons.school_outlined,
                              size: 32,
                              color: textCol,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Mis clases',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w400,
                                  color: textCol,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Contenido de clases (Loading, Vacío o Fila de hasta 3 tarjetas)
                        if (_isLoading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 36.0),
                            child: Center(
                              child: CircularProgressIndicator(),
                            ),
                          )
                        else if (_classes.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 28.0),
                            child: Center(
                              child: Text(
                                'No tienes clases asignadas',
                                style: TextStyle(
                                  fontSize: 15,
                                  color: textCol,
                                ),
                              ),
                            ),
                          )
                        else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: List.generate(_itemsPerPage, (index) {
                              if (index >= _classes.length) {
                                return const Expanded(child: SizedBox.shrink());
                              }

                              final classItem =
                              _classes[index] as Map<String, dynamic>;
                              final String className =
                                  classItem['name']?.toString() ??
                                      classItem['course']?.toString() ??
                                      'Clase ${classItem['id'] ?? index + 1}';
                              final int count =
                                  (classItem['studentsCount'] as num?)
                                      ?.toInt() ??
                                      0;

                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    left: index == 0 ? 0 : 4,
                                    right: index == _itemsPerPage - 1 ? 0 : 4,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: innerCardBg,
                                      borderRadius: BorderRadius.circular(22),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          className,
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w400,
                                            color: textCol,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          '$count alumnos',
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w400,
                                            color: textCol,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        InkWell(
                                          borderRadius:
                                          BorderRadius.circular(16),
                                          onTap: () =>
                                              _openClassInfo(classItem),
                                          child: Container(
                                            width: double.infinity,
                                            constraints: BoxConstraints(
                                              minHeight: 32 * btnScale,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: softPill,
                                              borderRadius:
                                              BorderRadius.circular(16),
                                            ),
                                            alignment: Alignment.center,
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                'Ver clase',
                                                style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w400,
                                                  color: _accessibilityInfo
                                                      .isDarkMode
                                                      ? Colors.black87
                                                      : Colors.white,
                                                ),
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

                        const SizedBox(height: 14),

                        // Barra de paginación: [ (<<)   1 de 1   (>>) ]
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14.0),
                          child: Container(
                            constraints: BoxConstraints(minHeight: 34 * btnScale),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: softPill,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Botón blanco <<
                                InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: (_currentPage > 1 && !_isLoading)
                                      ? () =>
                                      _loadClasses(page: _currentPage - 1)
                                      : null,
                                  child: Container(
                                    width: 44,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      Icons.keyboard_double_arrow_left,
                                      size: 20,
                                      color: (_currentPage > 1 && !_isLoading)
                                          ? Colors.black87
                                          : Colors.black38,
                                    ),
                                  ),
                                ),

                                // Indicador "1 de 1"
                                Flexible(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8.0),
                                    child: Text(
                                      '$_currentPage de $_totalPages',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w400,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ),
                                ),

                                // Botón blanco >>
                                InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: (_currentPage < _totalPages &&
                                      !_isLoading)
                                      ? () =>
                                      _loadClasses(page: _currentPage + 1)
                                      : null,
                                  child: Container(
                                    width: 44,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      Icons.keyboard_double_arrow_right,
                                      size: 20,
                                      color: (_currentPage < _totalPages &&
                                          !_isLoading)
                                          ? Colors.black87
                                          : Colors.black38,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // 3. BOTÓN "Ver mis alumnos" -> CONECTADO A ViewStudentsPage
                  _buildWideActionPill(
                    icon: Icons.wc_outlined,
                    label: 'Ver mis alumnos',
                    backgroundColor: outerCardBg,
                    textColor: textCol,
                    minHeight: 58 * btnScale,
                    onTap: _openViewStudents,
                  ),

                  const SizedBox(height: 18),

                  // 4. BOTÓN "Acceso a agenda"
                  _buildWideActionPill(
                    icon: Icons.edit_calendar_outlined,
                    label: 'Acceso a agenda',
                    backgroundColor: outerCardBg,
                    textColor: textCol,
                    minHeight: 58 * btnScale,
                    onTap: widget.onScheduleAccessTap,
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),

          // 5. PIE DE PÁGINA COPYRIGHT
          bottomNavigationBar: Container(
            color: _accessibilityInfo.cardColor,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Icon(Icons.copyright, size: 14, color: textCol),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Copyright Seluvis, 2026',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: textCol, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWideActionPill({
    required IconData icon,
    required String label,
    required Color backgroundColor,
    required Color textColor,
    required double minHeight,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6.0),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: minHeight),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 32,
                color: textColor,
              ),
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w400,
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(width: 32),
            ],
          ),
        ),
      ),
    );
  }
}