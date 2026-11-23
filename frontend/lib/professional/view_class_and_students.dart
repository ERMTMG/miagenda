import 'dart:convert';
import 'package:flutter/material.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../students/selected_student_profile.dart';

class ViewClassAndStudentsPage extends StatefulWidget {
  const ViewClassAndStudentsPage({super.key});

  @override
  State<ViewClassAndStudentsPage> createState() => _ViewClassAndStudentsPageState();
}

class _ViewClassAndStudentsPageState extends State<ViewClassAndStudentsPage> {
  final TextEditingController _searchController = TextEditingController();

  // Clase seleccionada actualmente (null = mostrando lista de clases del profesor)
  Map<String, dynamic>? _selectedClass;

  // Paginación local para datos de ejemplo
  int _currentPage = 1;
  final int _itemsPerPage = 8;

  final Map<String, String> _nombresRoles = {
    'student': 'Estudiante',
    'professional': 'Profesional',
    'family-tutor': 'Tutor Familiar',
    'administrator': 'Administrador',
  };

  // Datos de ejemplo (sin API todavía)
  final List _mockClasses = [
    {
      'id': 1,
      'className': 'Aula Girasol',
      'classGrade': '1º Primaria',
      'pictogramId': '7097',
      'members': [
        {'id': 101, 'name': 'Alejandro Ruiz', 'role': 'student', 'imageBinary': null},
        {'id': 102, 'name': 'Lucía Fernández', 'role': 'student', 'imageBinary': null},
        {'id': 103, 'name': 'Mateo Sánchez', 'role': 'student', 'imageBinary': null},
        {'id': 104, 'name': 'Sofía Martínez', 'role': 'student', 'imageBinary': null},
      ],
    },
    {
      'id': 2,
      'className': 'Aula Arcoíris',
      'classGrade': '2º Primaria',
      'pictogramId': '2250',
      'members': [
        {'id': 201, 'name': 'Hugo López', 'role': 'student', 'imageBinary': null},
        {'id': 202, 'name': 'Valeria Gómez', 'role': 'student', 'imageBinary': null},
        {'id': 203, 'name': 'Daniel Navarro', 'role': 'student', 'imageBinary': null},
      ],
    },
    {
      'id': 3,
      'className': 'Taller de Reprografía',
      'classGrade': 'Transición Vida Adulta',
      'pictogramId': '11314',
      'members': [
        {'id': 301, 'name': 'Carlos Jiménez', 'role': 'student', 'imageBinary': null},
        {'id': 302, 'name': 'Elena Torres', 'role': 'student', 'imageBinary': null},
        {'id': 303, 'name': 'Pablo Moreno', 'role': 'student', 'imageBinary': null},
        {'id': 304, 'name': 'Marta Díaz', 'role': 'student', 'imageBinary': null},
        {'id': 305, 'name': 'Javier Romero', 'role': 'student', 'imageBinary': null},
      ],
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectClass(Map<String, dynamic> classItem) {
    setState(() {
      _selectedClass = classItem;
      _searchController.clear();
      _currentPage = 1;
    });
  }

  void _backToClasses() {
    setState(() {
      _selectedClass = null;
      _searchController.clear();
      _currentPage = 1;
    });
  }

  void _openSelectedUserProfile(Map<String, dynamic> user) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SelectedStudentProfilePage(userData: user),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isViewingStudents = _selectedClass != null;
    final Color pillLilacColor = AppColors.primaryLilac.withOpacity(0.35);
    final String query = _searchController.text.trim().toLowerCase();

    // Filtrado local según estemos viendo clases o alumnos de una clase
    final List filteredItems = isViewingStudents
        ? List.from(_selectedClass!['members'] ?? [])
        .where((u) => (u['name'] ?? '').toString().toLowerCase().contains(query))
        .toList()
        : _mockClasses
        .where((c) =>
    (c['className'] ?? '').toString().toLowerCase().contains(query) ||
        (c['classGrade'] ?? '').toString().toLowerCase().contains(query))
        .toList();

    final int totalItems = filteredItems.length;
    final int totalPages = totalItems == 0 ? 1 : (totalItems / _itemsPerPage).ceil();
    final int safeCurrentPage = _currentPage.clamp(1, totalPages);
    final int startIndex = (safeCurrentPage - 1) * _itemsPerPage;
    final int endIndex = (startIndex + _itemsPerPage > totalItems)
        ? totalItems
        : startIndex + _itemsPerPage;
    final List paginatedItems =
    totalItems == 0 ? [] : filteredItems.sublist(startIndex, endIndex);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SeluvisAppBar(
        title: isViewingStudents
            ? (_selectedClass!['className']?.toString() ?? 'Alumnos de la clase')
            : 'Mis clases',
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // FILA SUPERIOR: Botón volver a clases (si estamos dentro) + Barra de búsqueda
              Row(
                children: [
                  if (isViewingStudents) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: _backToClasses,
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: pillLilacColor,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.black87,
                              size: 18,
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Clases',
                              style: TextStyle(
                                color: Colors.black87,
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],

                  // Barra de búsqueda
                  Expanded(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: pillLilacColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onChanged: (_) {
                          setState(() {
                            _currentPage = 1;
                          });
                        },
                        decoration: InputDecoration(
                          hintText: isViewingStudents
                              ? 'Buscar alumno...'
                              : 'Buscar clase o curso...',
                          hintStyle: const TextStyle(color: Colors.black54, fontSize: 14),
                          prefixIcon: const Icon(Icons.search, color: Colors.black87, size: 22),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.black54, size: 20),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                                _currentPage = 1;
                              });
                            },
                          )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // LISTA DE CÁPSULAS (Clases o Alumnos según el estado)
              Expanded(
                child: paginatedItems.isEmpty
                    ? Center(
                  child: Text(
                    isViewingStudents
                        ? 'No hay alumnos en esta clase para mostrar.'
                        : 'No tienes clases asignadas para mostrar.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.black54),
                  ),
                )
                    : ListView.separated(
                  itemCount: paginatedItems.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = paginatedItems[index];
                    return isViewingStudents
                        ? _buildStudentCapsule(item)
                        : _buildClassCapsule(item);
                  },
                ),
              ),

              const SizedBox(height: 12),

              // CONTROLES DE PAGINACIÓN EN PÍLDORAS LILA SUAVE
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: safeCurrentPage > 1
                        ? () => setState(() => _currentPage = safeCurrentPage - 1)
                        : null,
                    child: Container(
                      width: 60,
                      height: 38,
                      decoration: BoxDecoration(
                        color: pillLilacColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Transform.flip(
                        flipX: true,
                        child: Icon(
                          Icons.play_arrow_outlined,
                          color: safeCurrentPage > 1 ? Colors.black87 : Colors.black26,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
                    decoration: BoxDecoration(
                      color: pillLilacColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isViewingStudents
                          ? 'Página $safeCurrentPage-$totalPages ($totalItems alumnos)'
                          : 'Página $safeCurrentPage-$totalPages ($totalItems clases)',
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: safeCurrentPage < totalPages
                        ? () => setState(() => _currentPage = safeCurrentPage + 1)
                        : null,
                    child: Container(
                      width: 60,
                      height: 38,
                      decoration: BoxDecoration(
                        color: pillLilacColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        Icons.play_arrow_outlined,
                        color: safeCurrentPage < totalPages ? Colors.black87 : Colors.black26,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // BOTÓN VOLVER ABAJO A LA IZQUIERDA
              Align(
                alignment: Alignment.centerLeft,
                child: isViewingStudents
                    ? StandardBackButton(onPressed: _backToClasses)
                    : const StandardBackButton(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Cápsula estilo ClassesMenu
  Widget _buildClassCapsule(Map<String, dynamic> singleClass) {
    final String className = singleClass['className']?.toString() ?? 'Sin nombre';
    final String? pictogramId = singleClass['pictogramId']?.toString();
    final String grade = singleClass['classGrade']?.toString() ?? 'No asignado';
    final int memberCount = (singleClass['members'] as List?)?.length ?? 0;

    return InkWell(
      borderRadius: BorderRadius.circular(25),
      onTap: () => _selectClass(singleClass),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(25),
        ),
        child: Row(
          children: [
            if (pictogramId != null && pictogramId.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  'https://static.arasaac.org/pictograms/$pictogramId/${pictogramId}_300.png',
                  width: 38,
                  height: 38,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                  const Icon(Icons.class_outlined, size: 32, color: Colors.black54),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    className,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Curso: $grade • Alumnos: $memberCount',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.black54, size: 26),
          ],
        ),
      ),
    );
  }

  // Cápsula estilo UsersMenu (clicable hacia SelectedUserProfilePage)
  Widget _buildStudentCapsule(Map<String, dynamic> user) {
    final String name = user['name']?.toString() ?? 'Sin nombre';
    final String roleKey = user['role']?.toString() ?? 'student';
    final String? imageBinary = user['imageBinary']?.toString();

    return InkWell(
      borderRadius: BorderRadius.circular(25),
      onTap: () => _openSelectedUserProfile(user),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(25),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.primaryLilac.withOpacity(0.25),
              backgroundImage: (imageBinary != null && imageBinary.isNotEmpty)
                  ? MemoryImage(base64Decode(imageBinary))
                  : null,
              child: (imageBinary == null || imageBinary.isEmpty)
                  ? const Icon(
                Icons.person,
                color: Colors.black87,
                size: 22,
              )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    'Rol: ${_nombresRoles[roleKey] ?? roleKey}',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Colors.black54, size: 26),
          ],
        ),
      ),
    );
  }
}