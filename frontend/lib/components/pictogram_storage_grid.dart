import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';

class PictogramStorageGrid extends StatelessWidget {
  final List<ArasaacPictogram> pictograms;
  final Set<int>? favoriteIds; // Si es null, todos se pintan como favoritos (ej. en FavPictogramsPage)
  final ValueChanged<ArasaacPictogram> onSelect;
  final ValueChanged<ArasaacPictogram> onToggleFavorite;

  const PictogramStorageGrid({
    super.key,
    required this.pictograms,
    this.favoriteIds,
    required this.onSelect,
    required this.onToggleFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final int itemCount = pictograms.length > 9 ? pictograms.length : 9;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 18,
        mainAxisSpacing: 18,
        childAspectRatio: 1.0,
      ),
      itemBuilder: (context, index) {
        if (index >= pictograms.length) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.grey[400],
              borderRadius: BorderRadius.circular(18),
            ),
          );
        }

        final picto = pictograms[index];
        final bool isFav = favoriteIds == null || favoriteIds!.contains(picto.id);

        return GestureDetector(
          onTap: () => onSelect(picto),
          child: Stack(
            children: [
              Container(
                width: double.infinity,
                height: double.infinity,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.grey[400]!),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Image.network(
                        picto.imageUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.broken_image, color: Colors.grey),
                      ),
                    ),
                    if (picto.keyword.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        picto.keyword,
                        style: const TextStyle(fontSize: 10, color: Colors.black87),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              Positioned(
                top: 2,
                right: 2,
                child: GestureDetector(
                  onTap: () => onToggleFavorite(picto),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.85),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isFav ? Icons.star : Icons.star_border,
                      size: 16,
                      color: isFav ? Colors.amber[700] : Colors.black54,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}