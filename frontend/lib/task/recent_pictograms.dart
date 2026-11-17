import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../pictograms/pictogram_storage.dart';
import 'select_pictogram.dart';

// Colores Sikkens
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); // lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class RecentPictogramsPage extends StatefulWidget {
  const RecentPictogramsPage({super.key});

  @override
  State<RecentPictogramsPage> createState() => _RecentPictogramsPageState();
}

class _RecentPictogramsPageState extends State<RecentPictogramsPage> {
  final PictogramStorageService _storageService = PictogramStorageService();
  List<ArasaacPictogram> _recents = [];
  Set<int> _favoriteIds = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRecents();
  }

  Future<void> _loadRecents() async {
    final recents = await _storageService.getRecents();
    final favs = await _storageService.getFavorites();
    if (!mounted) return;
    setState(() {
      _recents = recents;
      _favoriteIds = favs.map((e) => e.id).toSet();
      _isLoading = false;
    });
  }

  Future<void> _toggleFavorite(ArasaacPictogram picto) async {
    await _storageService.toggleFavorite(picto);
    final favs = await _storageService.getFavorites();
    if (!mounted) return;
    setState(() {
      _favoriteIds = favs.map((e) => e.id).toSet();
    });
  }

  Future<void> _selectPictogram(ArasaacPictogram picto) async {
    await _storageService.addRecent(picto);
    if (!mounted) return;
    Navigator.pop(context, picto);
  }

  @override
  Widget build(BuildContext context) {
    final int itemCount = _recents.length > 9 ? _recents.length : 9;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leadingWidth: 90,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12.0, top: 6.0, bottom: 6.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const CircleAvatar(
              backgroundColor: ICON_COLORS,
              child: Text('Logo', style: TextStyle(color: Colors.white, fontSize: 10)),
            ),
          ),
        ),
        title: const Text(
          'Estamos viendo el menú de pictogramas recientes',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          maxLines: 2,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_outlined, color: Colors.black, size: 36),
            onPressed: () {},
          ),
        ],
        backgroundColor: ICON_COLORS,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Botón X arriba a la derecha
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.black, size: 30),
                  onPressed: () => Navigator.pop(context),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ),
              const SizedBox(height: 12),

              // Icono de historial + Título "Pictogramas recientes"
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history, size: 46, color: Colors.black),
                  SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      'Pictogramas recientes',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              // Cuadrícula de 3x3
              if (_isLoading)
                const SizedBox(
                  height: 260,
                  child: Center(
                    child: CircularProgressIndicator(color: ICON_COLORS),
                  ),
                )
              else
                GridView.builder(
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
                    if (index >= _recents.length) {
                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[400],
                          borderRadius: BorderRadius.circular(18),
                        ),
                      );
                    }

                    final picto = _recents[index];
                    final bool isFav = _favoriteIds.contains(picto.id);

                    return GestureDetector(
                      onTap: () => _selectPictogram(picto),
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
                              onTap: () => _toggleFavorite(picto),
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
                ),
              const SizedBox(height: 32),

              // Botón lila: Añadir pictograma
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final resultado = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SelectPictogramPage(),
                      ),
                    );

                    if (resultado != null && mounted) {
                      Navigator.pop(context, resultado);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ICON_COLORS,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Añadir pictograma',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w400),
                  ),
                ),
              ),

              // Espacio extra inferior para el botón flotante Volver
              const SizedBox(height: 60),
            ],
          ),
        ),
      ),

      // Botón flotante Volver
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.pop(context);
        },
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.arrow_back),
        label: const Text('Volver'),
      ),

      // Pie de página Copyright
      bottomNavigationBar: Container(
        color: Colors.grey[300],
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: const Row(
          children: [
            Icon(Icons.copyright, size: 14, color: Colors.black87),
            SizedBox(width: 8),
            Text(
              'Copyright Seluvis, 2026',
              style: TextStyle(color: Colors.black87, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}