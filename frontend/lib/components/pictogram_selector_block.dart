import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';

class PictogramSelectorBlock extends StatelessWidget {
  final ArasaacPictogram? pictogram;
  final Uint8List? customImageBytes;
  final VoidCallback onSelectTap;
  final VoidCallback onFavoritesTap;
  final VoidCallback onRecentTap;

  const PictogramSelectorBlock({
    super.key,
    this.pictogram,
    this.customImageBytes,
    required this.onSelectTap,
    required this.onFavoritesTap,
    required this.onRecentTap,
  });

  Widget _buildOptionButton(String label, VoidCallback onTap) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.grey[300],
        foregroundColor: Colors.black87,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        minimumSize: const Size(0, 32),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: onSelectTap,
          child: Container(
            width: 115,
            height: 115,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(18),
            ),
            child: pictogram != null
                ? Image.network(pictogram!.imageUrl, fit: BoxFit.contain)
                : customImageBytes != null
                ? ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(customImageBytes!, fit: BoxFit.cover),
            )
                : const Icon(Icons.image_outlined, size: 42, color: Colors.black38),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildOptionButton('Seleccionar pictograma', onSelectTap),
              const SizedBox(height: 8),
              _buildOptionButton('Pictogramas favoritos', onFavoritesTap),
              const SizedBox(height: 8),
              _buildOptionButton('Pictogramas recientes', onRecentTap),
            ],
          ),
        ),
      ],
    );
  }
}