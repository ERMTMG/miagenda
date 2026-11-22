import 'package:flutter/material.dart';
import 'app_colors.dart';

/// El botón flotante lila que usas en casi todos los formularios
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
    return FloatingActionButton.extended(
      onPressed: onPressed ?? () => Navigator.pop(context),
      backgroundColor: AppColors.primaryLilac,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.arrow_back),
      label: Text(label),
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
    return ElevatedButton(
      onPressed: onPressed ?? () => Navigator.pop(context),
      style: ElevatedButton.styleFrom(
        backgroundColor: isLilac ? AppColors.primaryLilac : Colors.grey[300],
        foregroundColor: isLilac ? Colors.white : Colors.black,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(25),
        ),
        elevation: 0,
      ),
      child: const Text('Volver', style: TextStyle(fontSize: 14)),
    );
  }
}