import 'package:flutter/material.dart';

class ArasaacPictogramBox extends StatelessWidget {
  final String? imageUrl;
  final double size;
  final double borderRadius;
  final double padding;
  final Color backgroundColor;

  const ArasaacPictogramBox({
    super.key,
    required this.imageUrl,
    this.size = 92,
    this.borderRadius = 24,
    this.padding = 6,
    this.backgroundColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: imageUrl != null
          ? Image.network(
        imageUrl!,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => Icon(
          Icons.image_outlined,
          size: size * 0.45,
          color: Colors.black54,
        ),
      )
          : Icon(
        Icons.image_outlined,
        size: size * 0.45,
        color: Colors.black38,
      ),
    );
  }
}