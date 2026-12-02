import 'package:flutter/material.dart';
import 'app_colors.dart';

class ScheduleSwitchPill extends StatelessWidget {
  final String label;
  final String? pictogramUrl;
  final VoidCallback onTap;

  const ScheduleSwitchPill({
    super.key,
    required this.label,
    this.pictogramUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(28),
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.softLilacPill,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (pictogramUrl != null)
              Image.network(
                pictogramUrl!,
                width: 32,
                height: 32,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.calendar_month,
                  size: 28,
                  color: Colors.black87,
                ),
              )
            else
              const Icon(
                Icons.calendar_month,
                size: 28,
                color: Colors.black87,
              ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w400,
                  color: Colors.black,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.keyboard_double_arrow_right_rounded,
              size: 30,
              color: Colors.black,
            ),
          ],
        ),
      ),
    );
  }
}