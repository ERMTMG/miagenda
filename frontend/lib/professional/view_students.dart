import 'dart:convert';
import 'package:flutter/material.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/user_accesibility_info.dart';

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

  late List _students;
  int _currentPage = 0;
  static const int _itemsPerPage = 9; // Cuadrícula 3x3 como en la captura

  static const List _defaultStudents = [
  {'id': 1, 'name': 'Guille', 'role': 'student', 'avatarColor': 0xFF8D5524},
  {'id': 2, 'name': 'Alicia', 'role': 'student', 'avatarColor': 0xFFFF69B4},
  {'id': 3, 'name': 'Daniel', 'role': 'student', 'avatarColor': 0xFF2C223E},
  ];

  @override
  void initState() {
    super.initState();
    if (widget.studentsList != null) {
      _students = widget.studentsList!
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } else {
      _students = List.from(_defaultStudents);
    }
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

        final int totalPages =
        _students.isEmpty ? 1 : (_students.length / _itemsPerPage).ceil();
        final int safePage = _currentPage.clamp(0, totalPages - 1);
        final int startIndex = safePage * _itemsPerPage;
        final List visibleStudents =
        _students.skip(startIndex).take(_itemsPerPage).toList();

        return Scaffold(
        backgroundColor: bgColor,
        appBar: const SeluvisAppBar(
        title: 'Mis alumnos',
        ),
        body: SafeArea(
        child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 14.0),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
        // 1. BOTÓN VOLVER ARRIBA A LA IZQUIERDA
        const Align(
        alignment: Alignment.centerLeft,
        child: StandardBackButton(),
        ),

        const SizedBox(height: 16),

        // 2. CONTENEDOR GRIS CON CUADRÍCULA 3x3 DE ALUMNOS + PAGINACIÓN
        Container(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
        decoration: BoxDecoration(
        color: outerCardBg,
        borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
        children: [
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
        // Huecos vacíos hasta completar los 9 espacios de la cuadrícula
        if (index >= visibleStudents.length) {
        return Container(
        decoration: BoxDecoration(
        color: innerCardBg,
        borderRadius: BorderRadius.circular(24),
        ),
        );
        }

        final student = visibleStudents[index];
        final String fullName =
        student['name']?.toString() ?? 'Alumno';
        final String firstName = fullName.split(' ').first;
        final String? studentImg =
        student['imageBinary']?.toString();
        final bool hasStudentImg =
        studentImg != null && studentImg.trim().isNotEmpty;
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
        // Nombre del alumno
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

        // Avatar circular (foto real o avatar ilustrado)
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

        // Píldora "Ver perfil"
        InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
        if (widget.onViewStudentProfileTap !=
        null) {
        widget.onViewStudentProfileTap!(
        Map<String, dynamic>.from(student),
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
        borderRadius: BorderRadius.circular(16),
        ),
        alignment: Alignment.center,
        child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
        'Ver perfil',
        style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: _accessibilityInfo.isDarkMode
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

        // Barra de paginación: [ (<<)   1 de 2   (>>) ]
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

        const SizedBox(height: 20),

        // 3. BOTÓN "Añadir una tarea para varios alumnos"
        Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6.0),
        child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: widget.onAddTaskForStudentsTap,
        child: Container(
        constraints: BoxConstraints(minHeight: 54 * btnScale),
        padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 12,
        ),
        decoration: BoxDecoration(
        color: outerCardBg,
        borderRadius: BorderRadius.circular(28),
        ),
        child: Row(
        children: [
        Icon(
        Icons.check_box_outlined,
        size: 28,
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
        fontSize: 16,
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

        const SizedBox(height: 12),
        ],
        ),
        ),
        ),

        // 4. PIE DE PÁGINA COPYRIGHT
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

  /// Avatar ilustrado tipo emoji infantil cuando el alumno no tiene foto en base64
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
}