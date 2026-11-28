import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../pictograms/pictogram_storage.dart';
import 'select_pictogram.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/pictogram_storage_grid.dart';

class RecentPictogramsPage extends StatefulWidget {
  const RecentPictogramsPage({super.key});

  @override
  State<RecentPictogramsPage> createState() => _RecentPictogramsPageState();
}

class _RecentPictogramsPageState extends State<RecentPictogramsPage> {
  final PictogramStorageService _storageService = PictogramStorageService();
  List _recents = [];
  Set _favoriteIds = {};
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
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SeluvisAppBar(
        title: 'Pictogramas recientes',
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

              // Icono de historial + Título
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

              // Contenido central sin cajas grises vacías por defecto
              if (_isLoading)
                const SizedBox(
                  height: 220,
                  child: Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primaryLilac),
                  ),
                )
              else if (_recents.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 54.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.history_toggle_off_rounded,
                        size: 56,
                        color: Colors.black26,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Aún no has usado ningún pictograma recientemente.',
                        style: TextStyle(color: Colors.black54, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                PictogramStorageGrid(
                  pictograms: _recents.cast<ArasaacPictogram>(),
                  favoriteIds: _favoriteIds.cast<int>(),
                  onSelect: _selectPictogram,
                  onToggleFavorite: _toggleFavorite,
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