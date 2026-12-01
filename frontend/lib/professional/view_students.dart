import 'dart:convert';
import 'package:flutter/material.dart';
import '../api/professional_manager.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/user_accesibility_info.dart';
import '../users/profile.dart';
import '../task/alta_tarea.dart';

class ViewStudentsPage extends StatefulWidget {
  final List? studentsList;
  final ValueChanged? onViewStudentProfileTap;
  final VoidCallback? onAddTaskForStudentsTap;

  const ViewStudentsPage({
    super.key,
    this.studentsList,
    this.onViewStudentProfileTap,
    this.onAddTaskForStudentsTap,
  });

  @override
  State<ViewStudentsPage> createState() => _ViewStudentsPageState();
}

class _ViewStudentsPageState extends State<ViewStudentsPage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final ProfessionalManager _professionalManager = ProfessionalManager();
  final TextEditingController _searchController = TextEditingController();

  List _students = [];
  bool _isLoading = false;
  String _searchQuery = '';
  int _currentPage = 0;
  static const int _itemsPerPage = 9; // Cuadrícula 3x3

  @override
  void initState() {
    super.initState();
    if (widget.studentsList != null) {
      _students = widget.studentsList!
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } else {
      _loadManagedStudents();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadManagedStudents() async {
    setState(() => _isLoading = true);

    if (_professionalManager.monitoredStudentIds.isEmpty &&
        !_professionalManager.hasProfile) {
      await _professionalManager.getProfile();
    }

    final Set<int> managedIds = _professionalManager.monitoredStudentIds.toSet();
    if (managedIds.isEmpty) {
      if (!mounted) return;
      setState(() {
        _students = [];
        _currentPage = 0;
        _isLoading = false;
      });
      return;
    }

    final List students =
    await _professionalManager.getStudentsFromUsersEndpoint(
      allowedIds: managedIds,
    );

    if (!mounted) return;
    setState(() {
      _students = students;
      _currentPage = 0;
      _isLoading = false;
    });
  }

  List get _filteredStudents {
    if (_searchQuery.trim().isEmpty) return _students;
    final query = _searchQuery.trim().toLowerCase();
    return _students.where((student) {
      final name = (student['name'] ?? student['username'] ?? '')
          .toString()
          .toLowerCase();
      return name.contains(query);
    }).toList();
  }

  void _openStudentProfile(Map<String, dynamic> studentData) {
    final Map<String, dynamic> safeStudent =
    Map<String, dynamic>.from(studentData);

    if (widget.onViewStudentProfileTap != null) {
      widget.onViewStudentProfileTap!(safeStudent);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ProfilePage(userData: safeStudent),
      ),
    );
  }

  void _openAddTaskForStudents() {
    if (widget.onAddTaskForStudentsTap != null) {
      widget.onAddTaskForStudentsTap!();
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AddTaskPage(userRole: 'professional'),
      ),
    );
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

        final List filtered = _filteredStudents;
        final int totalPages =
        filtered.isEmpty ? 1 : (filtered.length / _itemsPerPage).ceil();
        final int safePage = _currentPage.clamp(0, totalPages - 1);
        final int startIndex = safePage * _itemsPerPage;
        final List visibleStudents =
        filtered.skip(startIndex).take(_itemsPerPage).toList();

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Mis alumnos',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding:
              const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. FILA SUPERIOR: Botón volver + Buscador en forma de píldora
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const StandardBackButton(),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          height: 42 * btnScale.clamp(0.9, 1.15),
                          decoration: BoxDecoration(
                            color: outerCardBg,
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: TextField(
                            controller: _searchController,
                            onChanged: (value) {
                              setState(() {
                                _searchQuery = value;
                                _currentPage = 0;
                              });
                            },
                            style: TextStyle(color: textCol, fontSize: 15),
                            decoration: InputDecoration(
                              hintText: 'Buscar alumno...',
                              hintStyle: TextStyle(
                                color: textCol.withValues(alpha: 0.75),
                                fontSize: 15,
                              ),
                              prefixIcon: Icon(
                                Icons.search,
                                color: textCol,
                                size: 22,
                              ),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                icon: Icon(
                                  Icons.close,
                                  color: textCol,
                                  size: 20,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {
                                    _searchQuery = '';
                                    _currentPage = 0;
                                  });
                                },
                              )
                                  : null,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // 2. CONTENEDOR GRIS COMPACTO CON CUADRÍCULA 3x3 + PAGINACIÓN
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10.0),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
                      decoration: BoxDecoration(
                        color: outerCardBg,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        children: [
                          if (_isLoading)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 48.0),
                              child: Center(
                                child: CircularProgressIndicator(),
                              ),
                            )
                          else if (filtered.isEmpty)
                            Padding(
                              padding:
                              const EdgeInsets.symmetric(vertical: 36.0),
                              child: Center(
                                child: Text(
                                  _searchQuery.trim().isNotEmpty
                                      ? 'No se encontraron alumnos con "$_searchQuery"'
                                      : (_professionalManager.lastError ??
                                      'No tienes alumnos asignados'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: textCol,
                                  ),
                                ),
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
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 8,
                                childAspectRatio: 0.92,
                              ),
                              itemBuilder: (context, index) {
                                if (index >= visibleStudents.length) {
                                  return Container(
                                    decoration: BoxDecoration(
                                      color: innerCardBg,
                                      borderRadius: BorderRadius.circular(18),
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
                                (student['imageBinary'] ??
                                    student['imgBlob'])
                                    ?.toString();
                                final bool hasStudentImg = studentImg != null &&
                                    studentImg.trim().isNotEmpty;
                                final int hairColorHex =
                                    (student['avatarColor'] as num?)?.toInt() ??
                                        0xFF5D4037;

                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: innerCardBg,
                                    borderRadius: BorderRadius.circular(18),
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
                                          fontSize: 14,
                                          fontWeight: FontWeight.w400,
                                          color: textCol,
                                        ),
                                      ),
                                      Flexible(
                                        child: hasStudentImg
                                            ? CircleAvatar(
                                          radius: 17,
                                          backgroundImage: MemoryImage(
                                            base64Decode(studentImg),
                                          ),
                                        )
                                            : _buildIllustratedAvatar(
                                          Color(hairColorHex),
                                        ),
                                      ),
                                      InkWell(
                                        borderRadius: BorderRadius.circular(14),
                                        onTap: () =>
                                            _openStudentProfile(student),
                                        child: Container(
                                          width: double.infinity,
                                          constraints: BoxConstraints(
                                            minHeight: 23 * btnScale,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: softPill,
                                            borderRadius:
                                            BorderRadius.circular(14),
                                          ),
                                          alignment: Alignment.center,
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              'Ver perfil',
                                              style: TextStyle(
                                                fontSize: 11,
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

                          const SizedBox(height: 10),

                          // Barra de paginación: [ (<<)   1 de 2   (>>) ]
                          Padding(
                            padding:
                            const EdgeInsets.symmetric(horizontal: 14.0),
                            child: Container(
                              constraints:
                              BoxConstraints(minHeight: 30 * btnScale),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: softPill,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: safePage > 0
                                        ? () {
                                      setState(() {
                                        _currentPage = safePage - 1;
                                      });
                                    }
                                        : null,
                                    child: Container(
                                      width: 40,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        Icons.keyboard_double_arrow_left,
                                        size: 18,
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
                                          fontSize: 16,
                                          fontWeight: FontWeight.w400,
                                          color: Colors.black,
                                        ),
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: safePage < totalPages - 1
                                        ? () {
                                      setState(() {
                                        _currentPage = safePage + 1;
                                      });
                                    }
                                        : null,
                                    child: Container(
                                      width: 40,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        Icons.keyboard_double_arrow_right,
                                        size: 18,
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
                  ),

                  const SizedBox(height: 16),

                  // 3. BOTÓN "Añadir una tarea para varios alumnos" -> alta_tarea.dart
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6.0),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(28),
                      onTap: _openAddTaskForStudents,
                      child: Container(
                        constraints: BoxConstraints(minHeight: 50 * btnScale),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: outerCardBg,
                          borderRadius: BorderRadius.circular(28),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_box_outlined,
                              size: 26,
                              color: textCol,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Añadir una tarea para varios alumnos',
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                  color: textCol,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),

          // 4. PIE DE PÁGINA COPYRIGHT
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
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: const Color(0xFFFFD54F),
        shape: BoxShape.circle,
        border: Border.all(color: hairColor, width: 2.5),
      ),
      child: const Icon(
        Icons.face_rounded,
        size: 24,
        color: Colors.black87,
      ),
    );
  }
}