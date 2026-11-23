import 'package:flutter/material.dart';
import '../users/profile.dart';

//SE VA A USAR DENTRO DEL APPBAR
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
      onPressed: onTap ??
              () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfilePage()),
            );
          },
    );
  }
}