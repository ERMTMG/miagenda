import 'package:flutter/material.dart';
import '../api/auth_service.dart';
import '../select_my_class.dart';
import 'user_accesibility_info.dart';

class LogoutButton extends StatelessWidget {
  final bool isPillStyle; // Por si lo quieres redondeado grande o más cuadradito

  const LogoutButton({
    super.key,
    this.isPillStyle = true,
  });

  Future<void> _cerrarSesion(BuildContext context) async {
    await AuthService().logout();
    UserAccessibilityInfo().resetAll();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const SelectMyClassPage()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final accessibilityInfo = UserAccessibilityInfo();

    return ListenableBuilder(
      listenable: accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = accessibilityInfo.primaryColor;
        final Color fgColor =
        accessibilityInfo.isDarkMode ? Colors.black87 : Colors.white;
        final Color borderColor = accessibilityInfo.textColor;

        if (isPillStyle) {
          return SizedBox(
            width: double.infinity,
            height: 58,
            child: ElevatedButton(
              onPressed: () => _cerrarSesion(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: bgColor,
                foregroundColor: fgColor,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: Text(
                'Cerrar Sesión',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w400,
                  color: fgColor,
                ),
              ),
            ),
          );
        }

        // Estilo con icono y borde (el que tenías en AdminMenu)
        return ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: bgColor,
            foregroundColor: fgColor,
            padding: const EdgeInsets.symmetric(vertical: 20),
            side: BorderSide(color: borderColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () => _cerrarSesion(context),
          icon: const Icon(Icons.logout),
          label: const Text('Cerrar Sesión'),
        );
      },
    );
  }
}