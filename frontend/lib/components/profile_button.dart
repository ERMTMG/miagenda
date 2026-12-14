import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../api/auth_service.dart';
import '../users/profile.dart';

// SE VA A USAR DENTRO DEL APPBAR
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
    final authService = AuthService();
    authService.cargarImagenPerfil();

    return ValueListenableBuilder<Uint8List?>(
      valueListenable: authService.profileImageNotifier,
      builder: (context, imageBytes, _) {
        return IconButton(
          tooltip: 'Ver perfil',
          icon: imageBytes != null
              ? Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: color.withValues(alpha: 0.35),
                width: 1.5,
              ),
            ),
            child: ClipOval(
              child: Image.memory(
                imageBytes,
                width: size,
                height: size,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => Icon(
                  Icons.account_circle_outlined,
                  color: color,
                  size: size,
                ),
              ),
            ),
          )
              : Icon(
            Icons.account_circle_outlined,
            color: color,
            size: size,
          ),
          onPressed: onTap ??
                  () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ProfilePage(),
                  ),
                );
                authService.cargarImagenPerfil(force: true);
              },
        );
      },
    );
  }
}