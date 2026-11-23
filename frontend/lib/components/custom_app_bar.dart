import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'profile_button.dart';

//INCLUIMOS EL BOTON DE PERFIL AL APPBAR
class SeluvisAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? extraActions;
  final bool showProfileIcon;

  const SeluvisAppBar({
    super.key,
    required this.title,
    this.extraActions,
    this.showProfileIcon = true,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(
        title,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w400,
        ),
        maxLines: 2,
      ),
      centerTitle: true,
      backgroundColor: AppColors.primaryLilac,
      foregroundColor: Colors.white,
      automaticallyImplyLeading: false,
      elevation: 0,
      leadingWidth: 90,
      leading: Padding(
        padding: const EdgeInsets.only(left: 12.0, top: 6.0, bottom: 6.0),
        child: Image.asset(
          'imgs/seluvis.png',
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) =>
          const Icon(Icons.school, color: Colors.white, size: 32),
        ),
      ),
      actions: [
        if (extraActions != null) ...extraActions!,
        if (showProfileIcon)
          const Padding(
            padding: EdgeInsets.only(right: 8.0),
            child: ProfileButton(),
          ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}