import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../api/arasaac_service.dart';
import '../pictograms/pictogram_storage.dart';

// Colores Sikkens
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); // lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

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
  List<ArasaacPictogram> _pictograms = [];
  Set<int> _favoriteIds = {};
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
          'Estamos viendo el menú de seleccionar un pictograma',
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
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 8),

              // Título dinámico según modo (Seleccionar / Favoritos / Recientes)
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
                    hintStyle: const TextStyle(color: Colors.black87, fontSize: 14),
                    prefixIcon: IconButton(
                      icon: const Icon(Icons.search, color: Colors.black87, size: 22),
                      onPressed: _buscarPictogramas,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // Cuadrícula de 3x3
              if (_isLoading)
                const SizedBox(
                  height: 260,
                  child: Center(
                    child: CircularProgressIndicator(color: ICON_COLORS),
                  ),
                )
              else if (!mostrarPlaceholderInicial && _pictograms.isEmpty)
                SizedBox(
                  height: 260,
                  child: Center(
                    child: Text(
                      _currentMode == PictogramSelectionMode.favorites
                          ? 'Aún no tienes pictogramas favoritos guardados.\nPulsa la estrella en cualquier pictograma para añadirlo.'
                          : _currentMode == PictogramSelectionMode.recents
                          ? 'Aún no has usado ningún pictograma recientemente.'
                          : 'No se encontraron pictogramas con esa palabra.',
                      style: const TextStyle(color: Colors.black54, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: mostrarPlaceholderInicial ? 9 : _pictograms.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 18,
                    mainAxisSpacing: 18,
                    childAspectRatio: 1.0,
                  ),
                  itemBuilder: (context, index) {
                    if (mostrarPlaceholderInicial) {
                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.grey[400],
                          borderRadius: BorderRadius.circular(18),
                        ),
                      );
                    }

                    final picto = _pictograms[index];
                    final bool isFav = _favoriteIds.contains(picto.id);

                    return GestureDetector(
                      onTap: () => _seleccionarPictograma(picto),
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
                          // Botón estrellita para marcar/desmarcar favorito
                          Positioned(
                            top: 2,
                            right: 2,
                            child: GestureDetector(
                              onTap: () => _toggleFavorito(picto),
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
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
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
                    backgroundColor: ICON_COLORS,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.pop(context);
        },
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.arrow_back),
        label: const Text('Volver'),
      ),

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