import 'dart:convert';
import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../api/professional_manager.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/user_accesibility_info.dart';
import '../task/alta_tarea.dart';
import '../task/task_pool.dart';
import '../users/profile.dart';
import 'take_attendance.dart';

class ClassInfoPage extends StatefulWidget {
  final Map<String, dynamic> classData;
  final ValueChanged? onViewStudentProfileTap;
  final VoidCallback? onAddTaskForClassTap;
  final VoidCallback? onTakeAttendanceTap;

  const ClassInfoPage({
    super.key,
    required this.classData,
    this.onViewStudentProfileTap,
    this.onAddTaskForClassTap,
    this.onTakeAttendanceTap,
  });

  @override
  State<ClassInfoPage> createState() => _ClassInfoPageState();
}

class _ClassInfoPageState extends State<ClassInfoPage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final ArasaacService _arasaacService = ArasaacService();
  final ProfessionalManager _professionalManager = ProfessionalManager();

  List _students = [];
  bool _isLoadingStudents = false;
  String? _classPictoUrl;
  int _currentPage = 0;
  static const int _itemsPerPage = 6;

  @override
  void initState() {
    super.initState();
    _students = _extractStudents(widget.classData);
    _resolveClassVisuals();
    _loadClassStudents();
  }

  List _extractStudents(Map<String, dynamic> data) {
    final rawList = data['students'] ?? data['users'] ?? data['members'];
    if (rawList is List) {
      return rawList
          .whereType()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return [];
  }

  // Sustituye _loadClassStudents() por este:
  Future<void> _loadClassStudents() async {
    final int? classId = int.tryParse(
      (widget.classData['id'] ?? widget.classData['classId'] ?? '').toString(),
    );

    if (classId == null) return;

    setState(() => _isLoadingStudents = true);

    final students = await _professionalManager.getClassMembers(classId);

    if (!mounted) return;
    setState(() {
      _students = students;
      _currentPage = 0;
      _isLoadingStudents = false;
    });
  }

  Set<int> _extractStudentIds(Map<String, dynamic> data) {
    final Set<int> ids = {};
    final dynamic rawList = data['studentIds'] ??
        data['memberIds'] ??
        data['students'] ??
        data['users'] ??
        data['members'];

    if (rawList is List) {
      for (final item in rawList) {
        if (item is int) {
          ids.add(item);
        } else if (item is num) {
          ids.add(item.toInt());
        } else if (item is Map) {
          final parsed = int.tryParse(
              (item['id'] ?? item['userId'] ?? item['user_id'] ?? '')
                  .toString());
          if (parsed != null) ids.add(parsed);
        } else if (item != null) {
          final parsed = int.tryParse(item.toString());
          if (parsed != null) ids.add(parsed);
        }
      }
    }
    return ids;
  }

  Future<void> _resolveClassVisuals() async {
    final pictoId =
        widget.classData['pictogramId'] ?? widget.classData['arasaacId'];
    if (pictoId != null && pictoId.toString().trim().isNotEmpty) {
      final idStr = pictoId.toString().trim();
      if (mounted) {
        setState(() {
          _classPictoUrl =
          'https://static.arasaac.org/pictograms/$idStr/${idStr}_300.png';
        });
      }
      return;
    }

    try {
      final results = await _arasaacService.searchPictograms('aula');
      if (!mounted) return;
      if (results.isNotEmpty) {
        setState(() {
          _classPictoUrl = results.first.imageUrl;
        });
      }
    } catch (_) {
      // Sin conexión o sin pictograma disponible
    }
  }

  String _resolveClassName() {
    final raw = widget.classData['className'] ??
        widget.classData['name'] ??
        widget.classData['course'];
    if (raw != null && raw.toString().trim().isNotEmpty) {
      return raw.toString().trim();
    }
    final id = widget.classData['id'] ?? widget.classData['classId'];
    return id != null ? 'Clase $id' : 'Clase';
  }

  String? _resolveClassGrade() {
    final raw = widget.classData['classGrade'] ?? widget.classData['grade'];
    if (raw == null) return null;
    final text = raw.toString().trim();
    return text.isEmpty ? null : text;
  }

  List<AttendanceStudentItem> _mapStudentsForRollCall() {
    return _students
        .whereType()
        .map((raw) {
      final Map<String, dynamic> map = Map<String, dynamic>.from(raw);
      final String resolvedName = (map['name'] ??
          map['studentName'] ??
          map['nombre'] ??
          map['username'] ??
          'Alumno')
          .toString()
          .trim();
      final String resolvedId = (map['id'] ??
          map['studentId'] ??
          map['userId'] ??
          map['user_id'] ??
          resolvedName)
          .toString();

      return AttendanceStudentItem(
        id: resolvedId,
        name: resolvedName.isNotEmpty ? resolvedName : 'Alumno',
        isPresent: false,
        imageBase64:
        (map['imageBinary'] ?? map['imgBlob'] ?? map['imageBase64'])
            ?.toString(),
        imageUrl: (map['imageUrl'] ?? map['avatarUrl'])?.toString(),
        rawData: map,
      );
    })
        .toList();
  }

  void _openTakeAttendance() {
    if (widget.onTakeAttendanceTap != null) {
      widget.onTakeAttendanceTap!();
      return;
    }

    final String? classId =
    (widget.classData['id'] ?? widget.classData['classId'])?.toString();
    final List<AttendanceStudentItem> attendanceList =
    _mapStudentsForRollCall();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RollCallPage(
          classTitle: _resolveClassName(),
          classId: classId,
          students: attendanceList.isNotEmpty ? attendanceList : null,
        ),
      ),
    );
  }

  void _openAddTaskForClass() {
    if (widget.onAddTaskForClassTap != null) {
      widget.onAddTaskForClassTap!();
      return;
    }

    final int? classId = int.tryParse(
      (widget.classData['id'] ?? widget.classData['classId'] ?? '').toString(),
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTaskPage(
          userRole: 'professional',
          targetClassId: classId,
          targetClassName: _resolveClassName(),
          isVirtualTask: classId != null,
        ),
      ),
    );
  }

  void _openCreatedTasksForClass() {
    final int? classId = int.tryParse(
      (widget.classData['id'] ?? widget.classData['classId'] ?? '').toString(),
    );

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TaskPoolPage(
          userRole: 'professional',
          classId: classId,
          className: _resolveClassName(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String className = _resolveClassName();
    final String? classGrade = _resolveClassGrade();
    final String? classImageBase64 =
    widget.classData['imageBinary']?.toString();
    final bool hasCustomClassImage =
        classImageBase64 != null && classImageBase64.trim().isNotEmpty;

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
        final double btnScale =
        _accessibilityInfo.buttonScale.clamp(0.85, 1.25);

        final int totalPages =
        _students.isEmpty ? 1 : (_students.length / _itemsPerPage).ceil();
        final int safePage = _currentPage.clamp(0, totalPages - 1);
        final int startIndex = safePage * _itemsPerPage;
        final List visibleStudents =
        _students.skip(startIndex).take(_itemsPerPage).toList();

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Mis clases',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding:
              const EdgeInsets.symmetric(horizontal: 18.0, vertical: 14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. FILA SUPERIOR: Imagen de la clase + Nombre/Curso
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 96,
                          height: 68,
                          color: innerCardBg,
                          child: hasCustomClassImage
                              ? Image.memory(
                            base64Decode(classImageBase64),
                            fit: BoxFit.cover,
                          )
                              : (_classPictoUrl != null &&
                              _classPictoUrl!.isNotEmpty)
                              ? Image.network(
                            _classPictoUrl!,
                            fit: BoxFit.contain,
                            errorBuilder:
                                (context, error, stackTrace) => Icon(
                              Icons.school_outlined,
                              size: 42,
                              color: textCol,
                            ),
                          )
                              : Icon(
                            Icons.school_outlined,
                            size: 42,
                            color: textCol,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              className,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w400,
                                color: textCol,
                              ),
                            ),
                            if (classGrade != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                classGrade,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                  color: textCol.withValues(alpha: 0.75),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // 2. CONTENEDOR GRIS CON CUADRÍCULA 3x2 DE ALUMNOS + PAGINACIÓN
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
                    decoration: BoxDecoration(
                      color: outerCardBg,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Column(
                      children: [
                        if (_isLoadingStudents)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 48.0),
                            child: Center(
                              child: CircularProgressIndicator(),
                            ),
                          )
                        else
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _itemsPerPage,
                            gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 14,
                              childAspectRatio: 0.78,
                            ),
                            itemBuilder: (context, index) {
                              if (index >= visibleStudents.length) {
                                return Container(
                                  decoration: BoxDecoration(
                                    color: innerCardBg,
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                );
                              }

                              final student = visibleStudents[index];
                              final String fullName = (student['name'] ??
                                  student['username'] ??
                                  'Alumno')
                                  .toString();
                              final String firstName =
                                  fullName.trim().split(' ').first;
                              final String? studentImg =
                              student['imageBinary']?.toString();
                              final bool hasStudentImg = studentImg != null &&
                                  studentImg.trim().isNotEmpty;
                              final int hairColorHex =
                                  (student['avatarColor'] as num?)?.toInt() ??
                                      0xFF5D4037;

                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: innerCardBg,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Column(
                                  mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      firstName,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w400,
                                        color: textCol,
                                      ),
                                    ),
                                    Flexible(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 2.0),
                                        child: hasStudentImg
                                            ? CircleAvatar(
                                          radius: 22,
                                          backgroundImage: MemoryImage(
                                            base64Decode(studentImg),
                                          ),
                                        )
                                            : _buildIllustratedAvatar(
                                          Color(hairColorHex),
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(16),
                                      onTap: () {
                                        final safeStudent =
                                        Map<String, dynamic>.from(student);
                                        if (widget.onViewStudentProfileTap !=
                                            null) {
                                          widget.onViewStudentProfileTap!(
                                            safeStudent,
                                          );
                                        } else {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) => ProfilePage(
                                                userData: safeStudent,
                                                isCurrentUser: false,
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                      child: Container(
                                        width: double.infinity,
                                        constraints: BoxConstraints(
                                          minHeight: 28 * btnScale,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 4,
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
                                            'Ver perfil',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w400,
                                              color:
                                              _accessibilityInfo.isDarkMode
                                                  ? Colors.black87
                                                  : Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),

                        const SizedBox(height: 16),

                        // Barra de paginación: [ (<<)   1 de 1   (>>) ]
                        Padding(
                          padding:
                          const EdgeInsets.symmetric(horizontal: 14.0),
                          child: Container(
                            constraints:
                            BoxConstraints(minHeight: 34 * btnScale),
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
                                InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: safePage > 0
                                      ? () {
                                    setState(() {
                                      _currentPage = safePage - 1;
                                    });
                                  }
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
                                      color: safePage > 0
                                          ? Colors.black87
                                          : Colors.black38,
                                    ),
                                  ),
                                ),
                                Flexible(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8.0),
                                    child: Text(
                                      '${safePage + 1} de $totalPages',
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
                                InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: safePage < totalPages - 1
                                      ? () {
                                    setState(() {
                                      _currentPage = safePage + 1;
                                    });
                                  }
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
                                      color: safePage < totalPages - 1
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

                  const SizedBox(height: 22),

                  // 3. BOTÓN "Añadir una tarea para esta clase" -> alta_tarea.dart
                  _buildCheckActionPill(
                    label: 'Añadir una tarea para esta clase',
                    backgroundColor: outerCardBg,
                    textColor: textCol,
                    minHeight: 54 * btnScale,
                    onTap: _openAddTaskForClass,
                  ),

                  const SizedBox(height: 16),

                  // 4. BOTÓN "Pasar lista" -> roll_call_page.dart
                  _buildCheckActionPill(
                    label: 'Pasar lista',
                    backgroundColor: outerCardBg,
                    textColor: textCol,
                    minHeight: 54 * btnScale,
                    onTap: _openTakeAttendance,
                  ),

                  const SizedBox(height: 16),

                  // 5. BOTÓN "Ver tareas creadas de esta clase" -> task_pool.dart
                  _buildCheckActionPill(
                    label: 'Ver tareas creadas de esta clase',
                    backgroundColor: outerCardBg,
                    textColor: textCol,
                    minHeight: 54 * btnScale,
                    onTap: _openCreatedTasksForClass,
                  ),

                  const SizedBox(height: 18),

                  const Align(
                    alignment: Alignment.centerLeft,
                    child: StandardBackButton(),
                  ),

                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),

          // 5. PIE DE PÁGINA COPYRIGHT
          bottomNavigationBar: Container(
            color: _accessibilityInfo.cardColor,
            padding:
            const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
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

  Widget _buildIllustratedAvatar(Color hairColor) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: const Color(0xFFFFD54F),
        shape: BoxShape.circle,
        border: Border.all(color: hairColor, width: 3.0),
      ),
      child: const Icon(
        Icons.face_rounded,
        size: 30,
        color: Colors.black87,
      ),
    );
  }

  Widget _buildCheckActionPill({
    required String label,
    required Color backgroundColor,
    required Color textColor,
    required double minHeight,
    VoidCallback? onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6.0),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: minHeight),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(
            children: [
              Icon(
                Icons.check_box_outlined,
                size: 28,
                color: textColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w400,
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(width: 28),
            ],
          ),
        ),
      ),
    );
  }
}