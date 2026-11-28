import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../api/arasaac_service.dart';
import '../pictograms/pictogram_storage.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/pictogram_storage_grid.dart';

enum PictogramSelectionMode { search, favorites, recents }

class SelectPictogramPage extends StatefulWidget {
  final PictogramSelectionMode initialMode;

  const SelectPictogramPage({
    super.key,
    this.initialMode = PictogramSelectionMode.search,
  });

  @override
  State<SelectPictogramPage> createState() => _SelectPictogramPageState();
}

class _SelectPictogramPageState extends State<SelectPictogramPage> {
  final TextEditingController _searchController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final PictogramStorageService _storageService = PictogramStorageService();

  late PictogramSelectionMode _currentMode;
  List _pictograms = [];
  Set _favoriteIds = {};
  bool _isLoading = false;
  bool _hasSearched = false;

  @override
  void initState() {
    super.initState();
    _currentMode = widget.initialMode;
    _initData();
  }

  Future<void> _initData() async {
    final favs = await _storageService.getFavorites();
    if (!mounted) return;
    setState(() {
      _favoriteIds = favs.map((e) => e.id).toSet();
    });

    if (_currentMode == PictogramSelectionMode.favorites) {
      await _cargarFavoritos();
    } else if (_currentMode == PictogramSelectionMode.recents) {
      await _cargarRecientes();
    }
  }

  Future<void> _cargarFavoritos() async {
    setState(() {
      _isLoading = true;
      _currentMode = PictogramSelectionMode.favorites;
    });
    final favs = await _storageService.getFavorites();
    if (!mounted) return;
    setState(() {
      _pictograms = favs;
      _favoriteIds = favs.map((e) => e.id).toSet();
      _isLoading = false;
    });
  }

  Future<void> _cargarRecientes() async {
    setState(() {
      _isLoading = true;
      _currentMode = PictogramSelectionMode.recents;
    });
    final recents = await _storageService.getRecents();
    if (!mounted) return;
    setState(() {
      _pictograms = recents;
      _isLoading = false;
    });
  }

  Future<void> _buscarPictogramas() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _hasSearched = true;
      _currentMode = PictogramSelectionMode.search;
    });

    final resultados = await ArasaacService().searchPictograms(query);

    if (!mounted) return;
    setState(() {
      _pictograms = resultados;
      _isLoading = false;
    });
  }

  Future<void> _toggleFavorito(ArasaacPictogram picto) async {
    await _storageService.toggleFavorite(picto);
    final favs = await _storageService.getFavorites();
    if (!mounted) return;
    setState(() {
      _favoriteIds = favs.map((e) => e.id).toSet();
      if (_currentMode == PictogramSelectionMode.favorites) {
        _pictograms = favs;
      }
    });
  }

  Future<void> _seleccionarPictograma(ArasaacPictogram picto) async {
    await _storageService.addRecent(picto);
    if (!mounted) return;
    Navigator.pop(context, picto);
  }

  Future<void> _seleccionarImagenLocal() async {
    final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final Uint8List bytes = await picked.readAsBytes();
      if (!mounted) return;
      Navigator.pop(context, bytes);
    }
  }

  String get _tituloPantalla {
    switch (_currentMode) {
      case PictogramSelectionMode.favorites:
        return 'Pictogramas favoritos';
      case PictogramSelectionMode.recents:
        return 'Pictogramas recientes';
      case PictogramSelectionMode.search:
        return 'Seleccionar pictograma';
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool mostrarPlaceholderInicial =
        _currentMode == PictogramSelectionMode.search && !_hasSearched;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: SeluvisAppBar(
        title: _tituloPantalla,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 8),

              // Título dinámico según modo
              Text(
                _tituloPantalla,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 20),

              // Barra de búsqueda en forma de píldora
              Container(
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(25),
                ),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _buscarPictogramas(),
                  decoration: InputDecoration(
                    hintText: 'Buscar pictograma...',
                    hintStyle:
                    const TextStyle(color: Colors.black87, fontSize: 14),
                    prefixIcon: IconButton(
                      icon: const Icon(Icons.search,
                          color: Colors.black87, size: 22),
                      onPressed: _buscarPictogramas,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Contenido central sin cajas grises vacías por defecto
              if (_isLoading)
                const SizedBox(
                  height: 220,
                  child: Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primaryLilac),
                  ),
                )
              else if (mostrarPlaceholderInicial)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 54.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.image_search_rounded,
                        size: 56,
                        color: Colors.black26,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Escribe una palabra arriba para buscar pictogramas de ARASAAC',
                        style: TextStyle(color: Colors.black54, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else if (_pictograms.isEmpty)
                  SizedBox(
                    height: 220,
                    child: Center(
                      child: Text(
                        _currentMode == PictogramSelectionMode.favorites
                            ? 'Aún no tienes pictogramas favoritos guardados.\nPulsa la estrella en cualquier pictograma para añadirlo.'
                            : _currentMode == PictogramSelectionMode.recents
                            ? 'Aún no has usado ningún pictograma recientemente.'
                            : 'No se encontraron pictogramas con esa palabra.',
                        style:
                        const TextStyle(color: Colors.black54, fontSize: 14),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  PictogramStorageGrid(
                    pictograms: _pictograms.cast<ArasaacPictogram>(),
                    favoriteIds: _favoriteIds.cast<int>(),
                    onSelect: _seleccionarPictograma,
                    onToggleFavorite: _toggleFavorito,
                  ),
              const SizedBox(height: 30),

              // Botón gris: + Añadir una imagen
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _seleccionarImagenLocal,
                  icon: const Icon(Icons.add, color: Colors.black87, size: 26),
                  label: const Text(
                    'Añadir una imagen',
                    style: TextStyle(
                      color: Colors.black87,
                      fontSize: 15,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[400],
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Botón lila: Añadir pictograma de ARASAAC
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _buscarPictogramas,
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
                    'Añadir pictograma de ARASAAC',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w400),
                  ),
                ),
              ),

              const SizedBox(height: 60),
            ],
          ),
        ),
      ),

      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: const FloatingBackButton(),
    );
  }
}