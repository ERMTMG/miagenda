import 'package:flutter/material.dart';
import 'user_accesibility_info.dart';

/// El botón flotante que usas en casi todos los formularios
class FloatingBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String label;

  const FloatingBackButton({
    super.key,
    this.onPressed,
    this.label = 'Volver',
  });

  @override
  Widget build(BuildContext context) {
    final accessibilityInfo = UserAccessibilityInfo();

    return ListenableBuilder(
      listenable: accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = accessibilityInfo.primaryColor;
        final Color fgColor =
        accessibilityInfo.isDarkMode ? Colors.black87 : Colors.white;

        return FloatingActionButton.extended(
          onPressed: onPressed ?? () => Navigator.pop(context),
          backgroundColor: bgColor,
          foregroundColor: fgColor,
          icon: const Icon(Icons.arrow_back),
          label: Text(label),
        );
      },
    );
  }
}

/// El botón normal de volver (para meterlo dentro de Column o Align)
class StandardBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final bool isLilac;

  const StandardBackButton({
    super.key,
    this.onPressed,
    this.isLilac = true,
  });

  @override
  Widget build(BuildContext context) {
    final accessibilityInfo = UserAccessibilityInfo();

    return ListenableBuilder(
      listenable: accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = isLilac
            ? accessibilityInfo.primaryColor
            : (accessibilityInfo.isDarkMode
            ? accessibilityInfo.cardColor
            : Colors.grey[300]!);
        final Color fgColor = isLilac
            ? (accessibilityInfo.isDarkMode ? Colors.black87 : Colors.white)
            : accessibilityInfo.textColor;

        return ElevatedButton(
          onPressed: onPressed ?? () => Navigator.pop(context),
          style: ElevatedButton.styleFrom(
            backgroundColor: bgColor,
            foregroundColor: fgColor,
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(25),
            ),
            elevation: 0,
          ),
          child: const Text('Volver', style: TextStyle(fontSize: 14)),
        );
      },
    );
  }
}