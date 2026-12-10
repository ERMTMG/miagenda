import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class StandardForwardButton extends StatelessWidget {
  final Widget? destinationPage;
  final VoidCallback? onPressed;
  final bool replaceCurrent;
  final Object? popResult;

  const StandardForwardButton({
    super.key,
    this.destinationPage,
    this.onPressed,
    this.replaceCurrent = false,
    this.popResult,
  });

  void _handleTap(BuildContext context) {
    HapticFeedback.selectionClick();

    if (onPressed != null) {
      onPressed!();
      return;
    }

    if (destinationPage != null) {
      final route = MaterialPageRoute(builder: (_) => destinationPage!);
      if (replaceCurrent) {
        Navigator.of(context).pushReplacement(route);
      } else {
        Navigator.of(context).push(route);
      }
      return;
    }

    Navigator.of(context).pop(popResult);
  }

  @override
  Widget build(BuildContext context) {
    final bool isEnabled =
        onPressed != null || destinationPage != null || Navigator.of(context).canPop();

    return InkWell(
      customBorder: const CircleBorder(),
      onTap: isEnabled ? () => _handleTap(context) : null,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isEnabled ? Colors.black87 : Colors.black38,
            width: 3.0,
          ),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.arrow_forward_rounded,
          size: 34,
          color: isEnabled ? Colors.black87 : Colors.black38,
        ),
      ),
    );
  }
}