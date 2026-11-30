import 'dart:convert';
import 'package:flutter/material.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/logout_button.dart';
import '../components/user_accesibility_info.dart';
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
    final UserAccessibilityInfo accessibility = UserAccessibilityInfo();

    final String fullName =
    userData['name']?.toString().trim().isNotEmpty == true
        ? userData['name'].toString().trim()
        : 'Daniel';
    final String firstName = fullName.split(' ').first;
    final int? studentId = int.tryParse((userData['id'] ?? '').toString());
    final String roleKey = userData['role']?.toString() ?? 'student';
    final String roleLabel = (_nombresRoles[roleKey] ?? roleKey).toString();
    final String dietaryRestrictions =
        userData['dietaryRestrictions']?.toString() ??
            'Alimentación basada en plantas';
    final String? userImageBase64 = userData['imageBinary']?.toString();
    final bool hasCustomImage =
        userImageBase64 != null && userImageBase64.trim().isNotEmpty;

    return ListenableBuilder(
      listenable: accessibility,
      builder: (context, _) {
        final Color bgColor = accessibility.backgroundColor;
        final Color textCol = accessibility.textColor;
        final Color primary = accessibility.primaryColor;
        final Color cardBg = accessibility.cardColor;
        final Color pillBg = accessibility.isDarkMode
            ? Color.alphaBlend(primary.withValues(alpha: 0.22), cardBg)
            : accessibility.softPillColor;
        final double btnScale = accessibility.buttonScale.clamp(0.85, 1.25);
        final double fScale = accessibility.fontScale;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: SeluvisAppBar(
            title: 'Perfil de $firstName',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding:
              const EdgeInsets.symmetric(horizontal: 22.0, vertical: 14.0),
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
                          backgroundColor: pillBg,
                          backgroundImage:
                          MemoryImage(base64Decode(userImageBase64)),
                        )
                            : Icon(
                          Icons.account_circle_outlined,
                          size: 96,
                          color: textCol,
                        ),
                      ),
                      const SizedBox(width: 18),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              firstName,
                              style: TextStyle(
                                fontSize: 28 * fScale,
                                fontWeight: FontWeight.w400,
                                color: textCol,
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
                                color: pillBg,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                roleLabel,
                                style: TextStyle(
                                  fontSize: 15 * fScale,
                                  fontWeight: FontWeight.w400,
                                  color: textCol,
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
                              builder: (context) =>
                              const AccessibilityMenuPage(),
                            ),
                          );
                        },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: pillBg,
                      foregroundColor: textCol,
                      elevation: 3,
                      shadowColor: Colors.black38,
                      padding: EdgeInsets.symmetric(
                        horizontal: 22,
                        vertical: 14 * btnScale,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                        side: BorderSide(
                          color: primary.withValues(alpha: 0.55),
                          width: 1.5,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.draw_outlined,
                          size: 28,
                          color: textCol,
                        ),
                        Expanded(
                          child: Text(
                            'Ir a personalización',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18 * fScale,
                              fontWeight: FontWeight.w500,
                              color: textCol,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 20,
                          color: textCol,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 4. BLOQUE "Restricciones dietéticas"
                  _buildNestedSectionCard(
                    title: 'Restricciones dietéticas',
                    headerColor: pillBg,
                    bodyColor: cardBg,
                    textColor: textCol,
                    fontScale: fScale,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Text(
                        dietaryRestrictions,
                        style: TextStyle(
                          fontSize: 15 * fScale,
                          fontWeight: FontWeight.w400,
                          color: textCol,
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
                      height: 56 * btnScale,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Añadir tarea',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18 * fScale,
                          fontWeight: FontWeight.w400,
                          color: textCol,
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
                      height: 56 * btnScale,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: pillBg,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Ver horario',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18 * fScale,
                          fontWeight: FontWeight.w400,
                          color: textCol,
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
            color: cardBg,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Icon(Icons.copyright, size: 14, color: textCol),
                const SizedBox(width: 8),
                Text(
                  'Copyright Seluvis, 2026',
                  style: TextStyle(color: textCol, fontSize: 11),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNestedSectionCard({
    required String title,
    required Color headerColor,
    required Color bodyColor,
    required Color textColor,
    required double fontScale,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: headerColor,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16 * fontScale,
                fontWeight: FontWeight.w400,
                color: textColor,
              ),
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: bodyColor,
              borderRadius: BorderRadius.circular(26),
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}