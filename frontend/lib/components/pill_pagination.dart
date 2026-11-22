import 'package:flutter/material.dart';
import 'app_colors.dart';

class PillPagination extends StatelessWidget {
  final int currentPage; // Base 0 (ej: 0 para página 1)
  final int totalPages;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  const PillPagination({
    super.key,
    required this.currentPage,
    required this.totalPages,
    this.onPrevious,
    this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final bool canGoBack = currentPage > 0;
    final bool canGoForward = currentPage < totalPages - 1;

    return Container(
      width: 280,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.softLilacPill,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            customBorder: const CircleBorder(),
            onTap: canGoBack ? onPrevious : null,
            child: Container(
              width: 44,
              height: 30,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.keyboard_double_arrow_left_rounded,
                size: 26,
                color: canGoBack ? Colors.black : Colors.black38,
              ),
            ),
          ),
          Text(
            '${currentPage + 1} de $totalPages',
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w400,
              color: Colors.black,
            ),
          ),
          InkWell(
            customBorder: const CircleBorder(),
            onTap: canGoForward ? onNext : null,
            child: Container(
              width: 44,
              height: 30,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.keyboard_double_arrow_right_rounded,
                size: 26,
                color: canGoForward ? Colors.black : Colors.black38,
              ),
            ),
          ),
        ],
      ),
    );
  }
}