import 'dart:convert';
import 'package:flutter/material.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/logout_button.dart';
import '../task/alta_tarea.dart';
import './accesibilty_menu.dart';
import '../students/view_schedule_daily.dart';

class ProfilePage extends StatelessWidget {
  final Map userData;
  final VoidCallback? onPersonalizationTap;
  final VoidCallback? onScheduleAndTasksTap;
  final VoidCallback? onViewScheduleTap;

  const ProfilePage({
    super.key,
    this.userData = const {},
    this.onPersonalizationTap,
    this.onScheduleAndTasksTap,
    this.onViewScheduleTap,
  });

  static const Map _nombresRoles = {
    'student': 'Alumno',
    'professional': 'Profesional',
    'family-tutor': 'Tutor Familiar',
    'administrator': 'Administrador',
  };

  @override
  Widget build(BuildContext context) {
    final String fullName =
    userData['name']?.toString().trim().isNotEmpty == true
        ? userData['name'].toString().trim()
        : 'Daniel';
    final String firstName = fullName.split(' ').first;
    final int? studentId = int.tryParse((userData['id'] ?? '').toString());
    final String roleKey = userData['role']?.toString() ?? 'student';
    final String roleLabel =
    (_nombresRoles[roleKey] ?? roleKey).toString();
    final String dietaryRestrictions =
        userData['dietaryRestrictions']?.toString() ??
            'Alimentación basada en plantas';
    final String? userImageBase64 = userData['imageBinary']?.toString();
    final bool hasCustomImage =
        userImageBase64 != null && userImageBase64.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SeluvisAppBar(
        title: 'Perfil de $firstName',
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. BOTÓN VOLVER ARRIBA A LA IZQUIERDA
              const Align(
                alignment: Alignment.centerLeft,
                child: StandardBackButton(),
              ),

              const SizedBox(height: 8),

              // 2. AVATAR + NOMBRE Y PÍLDORA DE ROL ("Alumno")
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: hasCustomImage
                        ? CircleAvatar(
                      radius: 46,
                      backgroundColor: AppColors.softLilacPill,
                      backgroundImage:
                      MemoryImage(base64Decode(userImageBase64)),
                    )
                        : const Icon(
                      Icons.account_circle_outlined,
                      size: 96,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(width: 18),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          firstName,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w400,
                            color: Colors.black,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.softLilacPill,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            roleLabel,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w400,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // 3. BOTÓN PRESIONABLE "Ir a personalización" -> AccessibilityMenuPage
              ElevatedButton(
                onPressed: onPersonalizationTap ??
                        () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AccessibilityMenuPage(),
                        ),
                      );
                    },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.softLilacPill,
                  foregroundColor: Colors.black,
                  elevation: 3,
                  shadowColor: Colors.black38,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(28),
                    side: BorderSide(
                      color: AppColors.primaryLilac.withOpacity(0.55),
                      width: 1.5,
                    ),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.draw_outlined,
                      size: 28,
                      color: Colors.black87,
                    ),
                    Expanded(
                      child: Text(
                        'Ir a personalización',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                          color: Colors.black,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 20,
                      color: Colors.black87,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // 4. BLOQUE "Restricciones dietéticas"
              _buildNestedSectionCard(
                title: 'Restricciones dietéticas',
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Text(
                    dietaryRestrictions,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                      color: Colors.black87,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // 5. BOTÓN "Añadir tarea" -> alta_tarea.dart
              InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: onScheduleAndTasksTap ??
                        () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AddTaskPage(
                            userRole: roleKey,
                          ),
                        ),
                      );
                    },
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: AppColors.softLilacPill,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Añadir tarea',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w400,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // 6. BOTÓN "Ver horario" -> view_schedule_daily.dart
              InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: onViewScheduleTap ??
                        () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ScheduleViewDailyPage(
                            studentId: studentId,
                            studentName: fullName,
                          ),
                        ),
                      );
                    },
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: AppColors.softLilacPill,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Ver horario',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w400,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // 7. BOTÓN INFERIOR "Cerrar Sesión"
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.0),
                child: LogoutButton(),
              ),

              const SizedBox(height: 14),
            ],
          ),
        ),
      ),

      // 8. PIE DE PÁGINA COPYRIGHT
      bottomNavigationBar: Container(
        color: Colors.grey[300],
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: const Row(
          children: [
            Icon(Icons.copyright, size: 14, color: Colors.black87),
            SizedBox(width: 8),
            Text(
              'Copyright Seluvis, 2026',
              style: TextStyle(color: Colors.black87, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNestedSectionCard({
    required String title,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.softLilacPill,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w400,
                color: Colors.black87,
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(26),
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}