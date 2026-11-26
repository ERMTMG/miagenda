import 'package:flutter/material.dart';
import '../api/auth_service.dart';
import '../login.dart';
import 'app_colors.dart';
import '../accesible_login.dart';

class LogoutButton extends StatelessWidget {
  final bool isPillStyle; // Por si lo quieres redondeado grande o más cuadradito

  const LogoutButton({
    super.key,
    this.isPillStyle = true,
  });

  void _cerrarSesion(BuildContext context) {
    AuthService().logout();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const AccessibleLoginPage()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isPillStyle) {
      return SizedBox(
        width: double.infinity,
        height: 58,
        child: ElevatedButton(
          onPressed: () => _cerrarSesion(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryLilac,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
          ),
          child: const Text(
            'Cerrar Sesión',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w400,
              color: Colors.white,
            ),
          ),
        ),
      );
    }

    // Estilo con icono y borde (el que tenías en AdminMenu)
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primaryLilac,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 20),
        side: const BorderSide(color: Colors.black),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      onPressed: () => _cerrarSesion(context),
      icon: const Icon(Icons.logout),
      label: const Text('Cerrar Sesión'),
    );
  }
}