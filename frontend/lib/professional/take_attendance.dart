import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import '../api/arasaac_service.dart';
import '../components/back_buttons.dart';
import '../components/custom_app_bar.dart';
import '../components/user_accesibility_info.dart';
import '../api/professional_manager.dart';

class AttendanceStudentItem {
  final String id;
  final String name;
  final bool isPresent;
  final String? imageBase64;
  final String? imageUrl;
  final IconData fallbackIcon;
  final Map<String, dynamic> rawData;

  const AttendanceStudentItem({
    required this.id,
    required this.name,
    this.isPresent = false,
    this.imageBase64,
    this.imageUrl,
    this.fallbackIcon = Icons.face_rounded,
    this.rawData = const {},
  });

  factory AttendanceStudentItem.fromMap(Map<String, dynamic> map) {
    final String resolvedName = (map['name'] ??
        map['studentName'] ??
        map['nombre'] ??
        map['username'] ??
        'Alumno')
        .toString()
        .trim();

    final dynamic presentRaw =
        map['isPresent'] ?? map['present'] ?? map['attended'] ?? false;
    final bool resolvedPresent = presentRaw is bool
        ? presentRaw
        : (presentRaw is num ? presentRaw == 1 : false);

    return AttendanceStudentItem(
      id: (map['id'] ?? map['studentId'] ?? map['userId'] ?? resolvedName)
          .toString(),
      name: resolvedName.isNotEmpty ? resolvedName : 'Alumno',
      isPresent: resolvedPresent,
      imageBase64:
      (map['imageBinary'] ?? map['imgBlob'] ?? map['imageBase64'])
          ?.toString(),
      imageUrl: (map['imageUrl'] ?? map['avatarUrl'])?.toString(),
      rawData: Map<String, dynamic>.from(map),
    );
  }

  AttendanceStudentItem copyWith({
    String? id,
    String? name,
    bool? isPresent,
    String? imageBase64,
    String? imageUrl,
    IconData? fallbackIcon,
    Map<String, dynamic>? rawData,
  }) {
    return AttendanceStudentItem(
      id: id ?? this.id,
      name: name ?? this.name,
      isPresent: isPresent ?? this.isPresent,
      imageBase64: imageBase64 ?? this.imageBase64,
      imageUrl: imageUrl ?? this.imageUrl,
      fallbackIcon: fallbackIcon ?? this.fallbackIcon,
      rawData: rawData ?? this.rawData,
    );
  }
}

class RollCallPage extends StatefulWidget {
  final String classTitle;
  final String? classId;
  final List<AttendanceStudentItem>? students;
  final ValueChanged<List<AttendanceStudentItem>>? onFinishAttendance;

  const RollCallPage({
    super.key,
    this.classTitle = 'Clase 1',
    this.classId,
    this.students,
    this.onFinishAttendance,
  });

  static const List<AttendanceStudentItem> defaultStudents = [
    AttendanceStudentItem(
      id: 'stu-1',
      name: 'Guille',
      isPresent: true,
      fallbackIcon: Icons.face_retouching_natural_rounded,
    ),
    AttendanceStudentItem(
      id: 'stu-2',
      name: 'Alicia',
      isPresent: true,
      fallbackIcon: Icons.sentiment_satisfied_alt_rounded,
    ),
    AttendanceStudentItem(
      id: 'stu-3',
      name: 'Daniel',
      isPresent: false,
      fallbackIcon: Icons.face_rounded,
    ),
  ];

  @override
  State<RollCallPage> createState() => _RollCallPageState();
}

class _RollCallPageState extends State<RollCallPage> {
  static const int _studentsPerPage = 9;
  static const Color _lightPanelBg = Color(0xFFD9D9D9);
  static const Color _lightSlotBg = Color(0xFFE7E6E6);
  static const Color _lightPaginationBg = Color(0xFFD3C5CE);

  final UserAccessibilityInfo _accessibility = UserAccessibilityInfo();
  final ArasaacService _arasaacService = ArasaacService();
  final ProfessionalManager _professionalManager = ProfessionalManager();

  ArasaacPictogram? _pictoClase;
  late List<AttendanceStudentItem> _students;
  late DateTime _selectedDate;
  int _currentPage = 0;
  bool _isLoadingStudents = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();

    if (widget.students != null) {
      _students = List<AttendanceStudentItem>.from(widget.students!);
    } else if (widget.classId != null && widget.classId!.trim().isNotEmpty) {
      _students = [];
      _loadClassStudentsFromApi();
    } else {
      _students = List<AttendanceStudentItem>.from(RollCallPage.defaultStudents);
    }

    _loadClassPictogram();
  }

  @override
  void didUpdateWidget(covariant RollCallPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.students != oldWidget.students) {
      if (widget.students != null) {
        _students = List<AttendanceStudentItem>.from(widget.students!);
      } else if (widget.classId != null && widget.classId!.trim().isNotEmpty) {
        _loadClassStudentsFromApi();
      } else {
        _students =
        List<AttendanceStudentItem>.from(RollCallPage.defaultStudents);
      }
      final int maxPage = _totalPages - 1;
      if (_currentPage > maxPage) {
        _currentPage = maxPage < 0 ? 0 : maxPage;
      }
    }
  }

  Future<void> _loadClassStudentsFromApi() async {
    final int? parsedClassId = int.tryParse((widget.classId ?? '').trim());
    if (parsedClassId == null) return;

    setState(() => _isLoadingStudents = true);

    final members = await _professionalManager.getClassMembers(parsedClassId);
    if (!mounted) return;

    final List<AttendanceStudentItem> loaded = members
        .whereType()
        .map((raw) {
      final map = Map<String, dynamic>.from(raw);
      return AttendanceStudentItem.fromMap({
        ...map,
        'isPresent': false,
      });
    })
        .toList();

    setState(() {
      _students = loaded;
      _currentPage = 0;
      _isLoadingStudents = false;
    });
  }

  Future<void> _loadClassPictogram() async {
    try {
      final results = await _arasaacService.searchPictograms('clase');
      if (!mounted) return;
      if (results.isNotEmpty) {
        setState(() {
          _pictoClase = results.first;
        });
      }
    } catch (_) {
      // Fallback visual activo si no hay conexión
    }
  }

  int get _totalPages {
    if (_students.isEmpty) return 1;
    return ((_students.length + _studentsPerPage - 1) ~/ _studentsPerPage)
        .clamp(1, 999);
  }

  List<AttendanceStudentItem> get _currentPageStudents {
    final int start = _currentPage * _studentsPerPage;
    if (start >= _students.length) return const <AttendanceStudentItem>[];
    final int end = (start + _studentsPerPage).clamp(0, _students.length);
    return _students.sublist(start, end);
  }

  String _formatDisplayDate(DateTime date) {
    final DateTime now = DateTime.now();
    final bool isToday =
        date.year == now.year && date.month == now.month && date.day == now.day;
    final String dd = date.day.toString().padLeft(2, '0');
    final String mm = date.month.toString().padLeft(2, '0');
    final String yyyy = date.year.toString().padLeft(4, '0');
    return isToday ? 'Hoy · $dd/$mm/$yyyy' : '$dd/$mm/$yyyy';
  }

  Future<void> _pickAttendanceDate() async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 1, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _toggleStudentAttendance(int globalIndex) {
    if (_isSubmitting) return;
    if (globalIndex < 0 || globalIndex >= _students.length) return;
    final AttendanceStudentItem current = _students[globalIndex];
    final bool nextPresent = !current.isPresent;

    setState(() {
      _students[globalIndex] = current.copyWith(isPresent: nextPresent);
    });

    SemanticsService.sendAnnouncement(
      View.of(context),
      nextPresent
          ? '${current.name} marcado como presente'
          : '${current.name} desmarcado',
      TextDirection.ltr,
    );
  }

  void _previousPage() {
    if (_currentPage > 0) {
      setState(() {
        _currentPage--;
      });
    }
  }

  void _nextPage() {
    if (_currentPage < _totalPages - 1) {
      setState(() {
        _currentPage++;
      });
    }
  }

  Future<void> _onFinishPressed() async {
    if (_isSubmitting) return;

    final List<AttendanceStudentItem> snapshot =
    List<AttendanceStudentItem>.unmodifiable(_students);
    final int? parsedClassId = int.tryParse((widget.classId ?? '').trim());

    if (parsedClassId != null) {
      final List<int> missingStudentIds = _students
          .where((s) => !s.isPresent)
          .map((s) => int.tryParse(s.id.trim()))
          .whereType<int>()
          .toList();

      setState(() => _isSubmitting = true);

      final bool saved =
      await _professionalManager.submitClassAttendanceMisses(
        classId: parsedClassId,
        missingStudentIds: missingStudentIds,
        date: _selectedDate,
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (!saved) {
        final String err = _professionalManager.lastError ??
            'No se pudo guardar la lista de asistencia';
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final int presentCount = _students.length - missingStudentIds.length;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Lista guardada: $presentCount presentes, ${missingStudentIds.length} faltas',
          ),
          backgroundColor: const Color(0xFF2E7D32),
        ),
      );
    }

    if (widget.onFinishAttendance != null) {
      widget.onFinishAttendance!(snapshot);
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop(snapshot);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _accessibility,
      builder: (context, _) {
        final bool isDark = _accessibility.isDarkMode;
        final Color bgColor =
        isDark ? _accessibility.backgroundColor : Colors.white;
        final Color textCol = _accessibility.textColor;
        final Color panelBg = isDark ? _accessibility.cardColor : _lightPanelBg;
        final Color slotBg = isDark
            ? Color.alphaBlend(
          _accessibility.primaryColor.withValues(alpha: 0.14),
          _accessibility.cardColor,
        )
            : _lightSlotBg;
        final Color paginationBg = isDark
            ? Color.alphaBlend(
          _accessibility.primaryColor.withValues(alpha: 0.24),
          _accessibility.cardColor,
        )
            : _lightPaginationBg;
        final Color arrowBg = isDark ? bgColor : Colors.white;
        final double btnScale = _accessibility.buttonScale.clamp(0.85, 1.25);
        final double fScale = _accessibility.fontScale;

        final List<AttendanceStudentItem> pageStudents = _currentPageStudents;
        final int pageStartIndex = _currentPage * _studentsPerPage;
        final bool canGoBack = _currentPage > 0;
        final bool canGoForward = _currentPage < _totalPages - 1;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Mis clases',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Cabecera superior: Botón volver + pictograma clase + título y fecha
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const StandardBackButton(),
                      const SizedBox(width: 14),
                      _buildClassHeaderBadge(textCol, panelBg),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.classTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 22 * fScale,
                                fontWeight: FontWeight.w400,
                                color: textCol,
                              ),
                            ),
                            const SizedBox(height: 4),
                            InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: _isSubmitting ? null : _pickAttendanceDate,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: paginationBg,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.calendar_today_rounded,
                                      size: 14,
                                      color: textCol,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        _formatDisplayDate(_selectedDate),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13 * fScale,
                                          fontWeight: FontWeight.w500,
                                          color: textCol,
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
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Contenedor gris de pasar lista (3x3 por página + paginación)
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                    decoration: BoxDecoration(
                      color: panelBg,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Selecciona los alumnos que han venido',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16 * fScale,
                            fontWeight: FontWeight.w400,
                            color: textCol,
                          ),
                        ),

                        const SizedBox(height: 12),

                        if (_isLoadingStudents)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 56.0),
                            child: Center(
                              child: CircularProgressIndicator(),
                            ),
                          )
                        else if (_students.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 48.0),
                            child: Text(
                              'No hay alumnos en esta clase',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16 * fScale,
                                color: textCol,
                              ),
                            ),
                          )
                        else
                        // Cuadrícula 3x3 de 9 huecos por página
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _studentsPerPage,
                            gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.78,
                            ),
                            itemBuilder: (context, slotIndex) {
                              if (slotIndex < pageStudents.length) {
                                final int globalIndex =
                                    pageStartIndex + slotIndex;
                                final AttendanceStudentItem student =
                                pageStudents[slotIndex];
                                return _buildStudentTile(
                                  student: student,
                                  slotBg: slotBg,
                                  textCol: textCol,
                                  btnScale: btnScale,
                                  fScale: fScale,
                                  onTap: () =>
                                      _toggleStudentAttendance(globalIndex),
                                );
                              }

                              return _buildEmptyStudentSlot(slotBg: slotBg);
                            },
                          ),

                        const SizedBox(height: 16),

                        // Barra de paginación "<<  1 de 1  >>"
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: paginationBg,
                            borderRadius: BorderRadius.circular(26),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildPageArrow(
                                icon: Icons.keyboard_double_arrow_left_rounded,
                                enabled: canGoBack,
                                bgColor: arrowBg,
                                iconColor: textCol,
                                semanticLabel: 'Página anterior de alumnos',
                                onTap: _previousPage,
                              ),
                              Expanded(
                                child: Text(
                                  '${_currentPage + 1} de $_totalPages',
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 20 * fScale,
                                    fontWeight: FontWeight.w400,
                                    color: textCol,
                                  ),
                                ),
                              ),
                              _buildPageArrow(
                                icon: Icons.keyboard_double_arrow_right_rounded,
                                enabled: canGoForward,
                                bgColor: arrowBg,
                                iconColor: textCol,
                                semanticLabel: 'Página siguiente de alumnos',
                                onTap: _nextPage,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Botón inferior "Terminar"
                  Semantics(
                    button: true,
                    label: 'Terminar de pasar lista',
                    child: InkWell(
                      borderRadius: BorderRadius.circular(28),
                      onTap: _isSubmitting || _isLoadingStudents
                          ? null
                          : _onFinishPressed,
                      child: Container(
                        constraints: BoxConstraints(
                          minHeight: 54 * btnScale,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: panelBg,
                          borderRadius: BorderRadius.circular(28),
                        ),
                        alignment: Alignment.center,
                        child: _isSubmitting
                            ? SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: textCol,
                          ),
                        )
                            : Text(
                          'Terminar',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16 * fScale,
                            fontWeight: FontWeight.w400,
                            color: textCol,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: Container(
            color: panelBg,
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

  Widget _buildClassHeaderBadge(Color textCol, Color fallbackBg) {
    return Container(
      width: 102,
      height: 62,
      decoration: BoxDecoration(
        color: fallbackBg,
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: _pictoClase != null
          ? Image.network(
        _pictoClase!.imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Icon(
          Icons.groups_rounded,
          size: 36,
          color: textCol,
        ),
      )
          : Icon(
        Icons.groups_rounded,
        size: 36,
        color: textCol,
      ),
    );
  }

  Widget _buildStudentTile({
    required AttendanceStudentItem student,
    required Color slotBg,
    required Color textCol,
    required double btnScale,
    required double fScale,
    required VoidCallback onTap,
  }) {
    final bool hasBase64 =
        student.imageBase64 != null && student.imageBase64!.trim().isNotEmpty;
    final bool hasUrl =
        student.imageUrl != null && student.imageUrl!.trim().isNotEmpty;

    Widget avatarWidget;
    if (hasBase64) {
      avatarWidget = CircleAvatar(
        radius: 22 * btnScale,
        backgroundImage: MemoryImage(base64Decode(student.imageBase64!)),
      );
    } else if (hasUrl) {
      avatarWidget = CircleAvatar(
        radius: 22 * btnScale,
        backgroundImage: NetworkImage(student.imageUrl!),
      );
    } else {
      avatarWidget = Icon(
        student.fallbackIcon,
        size: 44 * btnScale,
        color: const Color(0xFFE7B819),
      );
    }

    return Semantics(
      button: true,
      selected: student.isPresent,
      label:
      '${student.name}, ${student.isPresent ? 'ha venido' : 'no marcado'}. Toca para cambiar',
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          decoration: BoxDecoration(
            color: slotBg,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                student.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15 * fScale,
                  fontWeight: FontWeight.w400,
                  color: textCol,
                ),
              ),
              avatarWidget,
              Container(
                width: 30 * btnScale,
                height: 30 * btnScale,
                decoration: BoxDecoration(
                  color: student.isPresent
                      ? const Color(0xFF28D61C)
                      : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.black, width: 2.0),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.check_rounded,
                  size: 20 * btnScale,
                  color: Colors.black,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyStudentSlot({required Color slotBg}) {
    return Container(
      decoration: BoxDecoration(
        color: slotBg,
        borderRadius: BorderRadius.circular(24),
      ),
    );
  }

  Widget _buildPageArrow({
    required IconData icon,
    required bool enabled,
    required Color bgColor,
    required Color iconColor,
    required String semanticLabel,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.42,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: enabled ? onTap : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(
              icon,
              size: 26,
              color: iconColor,
            ),
          ),
        ),
      ),
    );
  }
}