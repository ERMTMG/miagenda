import 'package:flutter/material.dart';
import 'components/custom_app_bar.dart';
import 'components/user_accesibility_info.dart';
import 'accesible_login.dart';
import 'login.dart';
import 'select_my_class.dart';

class SelectMyUserPage extends StatelessWidget {
  final VoidCallback? onStudentTap;
  final VoidCallback? onOtherTap;

  const SelectMyUserPage({
    super.key,
    this.onStudentTap,
    this.onOtherTap,
  });

  @override
  Widget build(BuildContext context) {
    final UserAccessibilityInfo accessibility = UserAccessibilityInfo();

    return ListenableBuilder(
      listenable: accessibility,
      builder: (context, _) {
        final Color bgColor = accessibility.backgroundColor;
        final Color textCol = accessibility.textColor;
        final Color cardBg = accessibility.cardColor;
        final double btnScale = accessibility.buttonScale.clamp(0.85, 1.25);
        final double fScale = accessibility.fontScale;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Elegir tipo de usuario',
            showProfileIcon: true,
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Pregunta principal centrada
                  Text(
                    'Qué eres?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32 * fScale,
                      fontWeight: FontWeight.w400,
                      color: textCol,
                    ),
                  ),

                  const SizedBox(height: 46),

                  // Dos botones en fila: "Alumno" y "Otro"
                  Row(
                    children: [
                      Expanded(
                        child: _buildRolePillButton(
                          label: 'Alumno',
                          backgroundColor: cardBg,
                          textColor: textCol,
                          height: 62 * btnScale,
                          fontSize: 24 * fScale,
                          onTap: onStudentTap ??
                                  () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) =>
                                    const SelectMyClassPage(),
                                  ),
                                );
                              },
                        ),
                      ),
                      const SizedBox(width: 22),
                      Expanded(
                        child: _buildRolePillButton(
                          label: 'Otro',
                          backgroundColor: cardBg,
                          textColor: textCol,
                          height: 62 * btnScale,
                          fontSize: 24 * fScale,
                          onTap: onOtherTap ??
                                  () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const LoginPage(),
                                  ),
                                );
                              },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 60),
                ],
              ),
            ),
          ),

          // Pie de página Copyright
          bottomNavigationBar: Container(
            color: cardBg,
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

  Widget _buildRolePillButton({
    required String label,
    required Color backgroundColor,
    required Color textColor,
    required double height,
    required double fontSize,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: height,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: textColor,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w400,
              color: textColor,
            ),
          ),
        ),
      ),
    );
  }
}