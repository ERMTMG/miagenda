import 'dart:convert';
import 'package:flutter/material.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/logout_button.dart';
import './accesibilty_menu.dart';

class ProfilePage extends StatelessWidget {
  final Map<String, dynamic> userData;
  final VoidCallback? onPersonalizationTap;
  final VoidCallback? onScheduleAndTasksTap;

  const ProfilePage({
    super.key,
    this.userData = const {},
    this.onPersonalizationTap,
    this.onScheduleAndTasksTap,
  });

  static const Map<String, String> _nombresRoles = {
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
    final String roleKey = userData['role']?.toString() ?? 'student';
    final String roleLabel = _nombresRoles[roleKey] ?? roleKey;
    final String username = userData['username']?.toString() ??
        fullName.toLowerCase().replaceAll(' ', '');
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

              const SizedBox(height: 4),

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

              const SizedBox(height: 22),

              // 3. BLOQUE "Datos de la cuenta"
              _buildNestedSectionCard(
                title: 'Datos de la cuenta',
                child: Column(
                  children: [
                    _buildAccountWhitePill(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black87, width: 1.5),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(
                          Icons.person_outline,
                          size: 30,
                          color: Colors.black87,
                        ),
                      ),
                      text: username,
                    ),
                    const SizedBox(height: 12),
                    _buildAccountWhitePill(
                      leading: const Icon(
                        Icons.lock_outline,
                        size: 34,
                        color: Colors.amber,
                      ),
                      text: '**********',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              // 4. BOTÓN "Ir a personalización" -> CONECTADO A AccessibilityMenuPage
              InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: onPersonalizationTap ??
                        () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AccessibilityMenuPage(),
                        ),
                      );
                    },
                child: Container(
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: AppColors.softLilacPill,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.draw_outlined,
                        size: 30,
                        color: Colors.black87,
                      ),
                      Expanded(
                        child: Text(
                          'Ir a personalización',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w400,
                            color: Colors.black,
                          ),
                        ),
                      ),
                      SizedBox(width: 30),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // 5. BLOQUE "Restricciones dietéticas"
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

              const SizedBox(height: 20),

              // 6. BOTÓN "Ver horario y añadir tareas"
              InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: onScheduleAndTasksTap,
                child: Container(
                  height: 56,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(
                    color: AppColors.softLilacPill,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Ver horario y añadir tareas',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w400,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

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

  Widget _buildAccountWhitePill({
    required Widget leading,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          leading,
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w400,
                color: Colors.black87,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}