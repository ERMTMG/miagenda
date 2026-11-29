//NO

import 'dart:convert';
import 'package:flutter/material.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../students/selected_student_profile.dart'; // Ajusta la ruta si selected_student_profile.dart está en otra carpeta

class ViewChildPage extends StatefulWidget {
  const ViewChildPage({super.key});

  @override
  State<ViewChildPage> createState() => _ViewChildPageState();
}

class _ViewChildPageState extends State<ViewChildPage> {
  final TextEditingController _searchController = TextEditingController();

  // Paginación local para datos de ejemplo (sin API todavía)
  int _currentPage = 1;
  final int _itemsPerPage = 8;

  final Map<String, String> _nombresRoles = {
    'student': 'Estudiante',
    'professional': 'Profesional',
    'family-tutor': 'Tutor Familiar',
    'administrator': 'Administrador',
  };

  // Datos de ejemplo de tutelados (sin API todavía)
  final List _mockChildren = [
    {'id': 101, 'name': 'Alejandro Ruiz', 'role': 'student', 'imageBinary': null},
    {'id': 102, 'name': 'Lucía Ruiz', 'role': 'student', 'imageBinary': null},
    {'id': 103, 'name': 'Mateo Sánchez', 'role': 'student', 'imageBinary': null},
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openSelectedStudentProfile(Map<String, dynamic> child) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SelectedStudentProfilePage(userData: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color pillLilacColor = AppColors.primaryLilac.withOpacity(0.35);
    final String query = _searchController.text.trim().toLowerCase();

    // Filtrado local por nombre
    final List filteredChildren = _mockChildren
        .where((c) => (c['name'] ?? '').toString().toLowerCase().contains(query))
        .toList();

    final int totalItems = filteredChildren.length;
    final int totalPages = totalItems == 0 ? 1 : (totalItems / _itemsPerPage).ceil();
    final int safeCurrentPage = _currentPage.clamp(1, totalPages);
    final int startIndex = (safeCurrentPage - 1) * _itemsPerPage;
    final int endIndex = (startIndex + _itemsPerPage > totalItems)
        ? totalItems
        : startIndex + _itemsPerPage;
    final List paginatedChildren =
    totalItems == 0 ? [] : filteredChildren.sublist(startIndex, endIndex);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SeluvisAppBar(
        title: 'Mis tutelados',
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // FILA SUPERIOR: Barra de búsqueda
              Container(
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
                    hintText: 'Buscar tutelado...',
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

              const SizedBox(height: 20),

              // LISTA DE CÁPSULAS DE TUTELADOS
              Expanded(
                child: paginatedChildren.isEmpty
                    ? const Center(
                  child: Text(
                    'No tienes tutelados asignados para mostrar.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54),
                  ),
                )
                    : ListView.separated(
                  itemCount: paginatedChildren.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final child = paginatedChildren[index];
                    return _buildChildCapsule(child);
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
                      'Página $safeCurrentPage-$totalPages ($totalItems tutelados)',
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
              const Align(
                alignment: Alignment.centerLeft,
                child: StandardBackButton(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChildCapsule(Map<String, dynamic> child) {
    final String name = child['name']?.toString() ?? 'Sin nombre';
    final String roleKey = child['role']?.toString() ?? 'student';
    final String? imageBinary = child['imageBinary']?.toString();

    return InkWell(
      borderRadius: BorderRadius.circular(25),
      onTap: () => _openSelectedStudentProfile(child),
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