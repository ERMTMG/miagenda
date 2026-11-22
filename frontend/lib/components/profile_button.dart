import 'package:flutter/material.dart';
// Cuando tengas creada la pantalla de perfil, la importas aquí:
// import '../ver_perfil.dart';

class ProfileButton extends StatelessWidget {
  final VoidCallback? onTap;
  final double size;
  final Color color;

  const ProfileButton({
    super.key,
    this.onTap,
    this.size = 38.0,
    this.color = Colors.black,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Ver perfil',
      icon: Icon(
        Icons.account_circle_outlined,
        color: color,
        size: size,
      ),
      onPressed: onTap ?? () {
        // Aquí metes la navegación por defecto a tu pantalla de perfil:
        /*
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const VerPerfilPage()),
        );
        */
      },
    );
  }
}