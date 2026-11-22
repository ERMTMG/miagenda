import 'package:flutter/material.dart';
import 'app_colors.dart';

class SeluvisAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final bool isSubtitleStyle;
  final bool showUserIcon;
  final VoidCallback? onUserTap;
  final List<Widget>? extraActions;

  const SeluvisAppBar({
    super.key,
    required this.title,
    this.isSubtitleStyle = false,
    this.showUserIcon = true,
    this.onUserTap,
    this.extraActions,
  });

  @override
  Widget build(BuildContext context) {
    return AppBar(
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
          errorBuilder: (_, __, ___) => const CircleAvatar(
            backgroundColor: AppColors.primaryLilac,
            child: Text('Logo', style: TextStyle(color: Colors.white, fontSize: 10)),
          ),
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: Colors.white,
          fontSize: isSubtitleStyle ? 14 : 22,
          fontWeight: isSubtitleStyle ? FontWeight.w400 : FontWeight.w500,
        ),
        maxLines: 2,
      ),
      centerTitle: !isSubtitleStyle,
      actions: [
        if (extraActions != null) ...extraActions!,
        if (showUserIcon)
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: IconButton(
              icon: const Icon(
                Icons.account_circle_outlined,
                color: Colors.black,
                size: 38,
              ),
              onPressed: onUserTap ?? () {
                // Aquí puedes meter la navegación al perfil en un futuro
              },
            ),
          ),
      ],
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}