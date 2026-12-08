import 'package:flutter/material.dart';
import 'profile_button.dart';
import 'user_accesibility_info.dart';

// INCLUIMOS EL BOTON DE PERFIL AL APPBAR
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
    final accessibilityInfo = UserAccessibilityInfo();

    return ListenableBuilder(
      listenable: accessibilityInfo,
      builder: (context, _) {
        final Color barColor = accessibilityInfo.primaryColor;
        final Color fgColor =
        accessibilityInfo.isDarkMode ? Colors.black87 : Colors.white;

        return AppBar(
          title: Text(
            title,
            style: TextStyle(
              color: fgColor,
              fontSize: 20,
              fontWeight: FontWeight.w400,
            ),
            maxLines: 2,
          ),
          centerTitle: true,
          backgroundColor: barColor,
          foregroundColor: fgColor,
          automaticallyImplyLeading: false,
          elevation: 0,
          leadingWidth: 90,
          leading: Padding(
            padding: const EdgeInsets.only(left: 12.0, top: 6.0, bottom: 6.0),
            child: Image.asset(
              'imgs/seluvis.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  Icon(Icons.school, color: fgColor, size: 32),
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
      },
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}