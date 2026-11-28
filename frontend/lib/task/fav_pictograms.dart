import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../pictograms/pictogram_storage.dart';
import 'select_pictogram.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/pictogram_storage_grid.dart';

class FavPictogramsPage extends StatefulWidget {
  const FavPictogramsPage({super.key});

  @override
  State<FavPictogramsPage> createState() => _FavPictogramsPageState();
}

class _FavPictogramsPageState extends State<FavPictogramsPage> {
  final PictogramStorageService _storageService = PictogramStorageService();
  List _favorites = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final favs = await _storageService.getFavorites();
    if (!mounted) return;
    setState(() {
      _favorites = favs;
      _isLoading = false;
    });
  }

  Future<void> _removeFavorite(ArasaacPictogram picto) async {
    await _storageService.toggleFavorite(picto);
    await _loadFavorites();
  }

  Future<void> _selectPictogram(ArasaacPictogram picto) async {
    await _storageService.addRecent(picto);
    if (!mounted) return;
    Navigator.pop(context, picto);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SeluvisAppBar(
        title: 'Pictogramas favoritos',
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

              // Estrella grande + Título
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 48,
                    height: 48,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Icon(Icons.star, size: 48, color: Colors.black),
                        Icon(Icons.star, size: 36, color: Colors.grey[400]),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Flexible(
                    child: Text(
                      'Pictogramas favoritos',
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

              // Contenido central sin cajas grises vacías por defecto
              if (_isLoading)
                const SizedBox(
                  height: 220,
                  child: Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primaryLilac),
                  ),
                )
              else if (_favorites.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 54.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star_border_rounded,
                        size: 56,
                        color: Colors.black26,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Aún no tienes pictogramas favoritos guardados.\nPulsa «Añadir pictograma» o marca la estrella en uno para guardarlo.',
                        style: TextStyle(color: Colors.black54, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                PictogramStorageGrid(
                  pictograms: _favorites.cast<ArasaacPictogram>(),
                  onSelect: _selectPictogram,
                  onToggleFavorite: _removeFavorite,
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

                    if (resultado is ArasaacPictogram) {
                      final yaExiste =
                      _favorites.any((f) => f.id == resultado.id);
                      if (!yaExiste) {
                        await _storageService.toggleFavorite(resultado);
                      }
                      await _loadFavorites();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryLilac,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        vertical: 14, horizontal: 20),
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

              const SizedBox(height: 60),
            ],
          ),
        ),
      ),

      // Botón flotante Volver
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: const FloatingBackButton(),
    );
  }
}