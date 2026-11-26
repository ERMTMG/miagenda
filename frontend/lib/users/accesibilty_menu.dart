import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';

class AccessibilityMenuPage extends StatefulWidget {
  const AccessibilityMenuPage({super.key});

  @override
  State<AccessibilityMenuPage> createState() => _AccessibilityMenuPageState();
}

class _AccessibilityMenuPageState extends State<AccessibilityMenuPage> {
  final ArasaacService _arasaacService = ArasaacService();

  // Pictogramas de ARASAAC para los bloques de personalización
  ArasaacPictogram? _pictoTamano;
  ArasaacPictogram? _pictoBoton;
  ArasaacPictogram? _pictoLetra;
  ArasaacPictogram? _pictoColores;

  // Pictogramas de los 8 huecos de temas de colores (los 4 primeros del wireframe + 4 huecos extra)
  final List<String> _themeKeywords = [
    'playa',
    'volcán',
    'prado',
    'hada',
  ];
  final List<ArasaacPictogram?> _themePictograms = List.filled(8, null);

  // Estado interactivo de accesibilidad
  double _buttonScale = 1.0; // 'n' = 1.0
  double _fontScale = 1.0; // 'n' = 1.0
  bool _isDarkMode = false;
  int _selectedThemeIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadPictograms();
  }

  Future<void> _loadPictograms() async {
    try {
      final headerFutures = [
        _arasaacService.searchPictograms('tamaño'),
        _arasaacService.searchPictograms('botón'),
        _arasaacService.searchPictograms('letra'),
        _arasaacService.searchPictograms('colores'),
      ];

      final themeFutures = _themeKeywords
          .map((word) => _arasaacService.searchPictograms(word))
          .toList();

      final results = await Future.wait([...headerFutures, ...themeFutures]);

      if (!mounted) return;
      setState(() {
        if (results[0].isNotEmpty) _pictoTamano = results[0].first;
        if (results[1].isNotEmpty) _pictoBoton = results[1].first;
        if (results[2].isNotEmpty) _pictoLetra = results[2].first;
        if (results[3].isNotEmpty) _pictoColores = results[3].first;

        for (int i = 0; i < _themeKeywords.length; i++) {
          final list = results[4 + i];
          if (list.isNotEmpty) {
            _themePictograms[i] = list.first;
          }
        }
      });
    } catch (_) {
      // Si falla la conexión, los fallbacks visuales cubren cada icono
    }
  }

  void _updateButtonScale(double delta) {
    setState(() {
      _buttonScale = (_buttonScale + delta).clamp(0.8, 1.4);
    });
  }

  void _resetButtonScale() {
    setState(() {
      _buttonScale = 1.0;
    });
  }

  void _updateFontScale(double delta) {
    setState(() {
      _fontScale = (_fontScale + delta).clamp(0.8, 1.5);
    });
  }

  void _resetFontScale() {
    setState(() {
      _fontScale = 1.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SeluvisAppBar(
        title: 'Personalización',
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. BLOQUE: TAMAÑO DE BOTÓN
              _buildScaleControlCard(
                title: 'Tamaño de boton',
                secondPictogram: _pictoBoton,
                fallbackSecondIcon: Icons.radio_button_checked,
                currentScale: _buttonScale,
                onIncrease: () => _updateButtonScale(0.1),
                onReset: _resetButtonScale,
                onDecrease: () => _updateButtonScale(-0.1),
              ),

              const SizedBox(height: 16),

              // 2. BLOQUE: TAMAÑO DE LETRA
              _buildScaleControlCard(
                title: 'Tamaño de letra',
                secondPictogram: _pictoLetra,
                fallbackSecondIcon: Icons.text_fields_rounded,
                currentScale: _fontScale,
                onIncrease: () => _updateFontScale(0.1),
                onReset: _resetFontScale,
                onDecrease: () => _updateFontScale(-0.1),
              ),

              const SizedBox(height: 16),

              // 3. BLOQUE: MODO CLARO / MODO OSCURO
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.softLilacPill,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildModePill(
                        label: 'Modo claro',
                        isSelected: !_isDarkMode,
                        onTap: () => setState(() => _isDarkMode = false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildModePill(
                        label: 'Modo oscuro',
                        isSelected: _isDarkMode,
                        onTap: () => setState(() => _isDarkMode = true),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 4. BLOQUE: TEMAS DE COLORES (Píldora cabecera + Cuadrícula 4x2)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.softLilacPill,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  children: [
                    // Cabecera gris con pictograma de colores + "Temas de colores"
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_pictoColores != null)
                            Image.network(
                              _pictoColores!.imageUrl,
                              width: 46,
                              height: 46,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.palette_outlined,
                                size: 38,
                                color: Colors.black87,
                              ),
                            )
                          else
                            const Icon(
                              Icons.palette_outlined,
                              size: 38,
                              color: Colors.black87,
                            ),
                          const SizedBox(width: 12),
                          const Text(
                            'Temas de colores',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Cuadrícula de 4 columnas x 2 filas
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 8,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.95,
                      ),
                      itemBuilder: (context, index) {
                        final picto = _themePictograms[index];
                        final bool isSelected = _selectedThemeIndex == index;

                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedThemeIndex = index;
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.grey[300],
                              borderRadius: BorderRadius.circular(8),
                              border: isSelected
                                  ? Border.all(
                                color: AppColors.primaryLilac,
                                width: 2.5,
                              )
                                  : Border.all(
                                color: Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                            child: picto != null
                                ? Image.network(
                              picto.imageUrl,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                              const SizedBox.shrink(),
                            )
                                : const SizedBox.shrink(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // BOTÓN VOLVER ABAJO A LA IZQUIERDA
              const Align(
                alignment: Alignment.centerLeft,
                child: StandardBackButton(),
              ),
            ],
          ),
        ),
      ),

      // PIE DE PÁGINA COPYRIGHT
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

  Widget _buildScaleControlCard({
    required String title,
    required ArasaacPictogram? secondPictogram,
    required IconData fallbackSecondIcon,
    required double currentScale,
    required VoidCallback onIncrease,
    required VoidCallback onReset,
    required VoidCallback onDecrease,
  }) {
    final bool isNormal = (currentScale - 1.0).abs() < 0.01;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.softLilacPill,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w400,
                color: Colors.black,
              ),
            ),
          ),
          Row(
            children: [
              // Píldora gris izquierda con los 2 pictogramas de ARASAAC
              Expanded(
                flex: 5,
                child: Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(32),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      if (_pictoTamano != null)
                        Image.network(
                          _pictoTamano!.imageUrl,
                          width: 46,
                          height: 46,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.photo_size_select_small,
                            size: 36,
                            color: Colors.red,
                          ),
                        )
                      else
                        const Icon(
                          Icons.photo_size_select_small,
                          size: 36,
                          color: Colors.red,
                        ),
                      if (secondPictogram != null)
                        Image.network(
                          secondPictogram.imageUrl,
                          width: 46,
                          height: 46,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Icon(
                            fallbackSecondIcon,
                            size: 38,
                            color: Colors.black87,
                          ),
                        )
                      else
                        Icon(
                          fallbackSecondIcon,
                          size: 38,
                          color: Colors.black87,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Botón +
              _buildRoundControlPill(
                label: '+',
                onTap: onIncrease,
              ),
              const SizedBox(width: 6),

              // Botón n (normal / reset)
              _buildRoundControlPill(
                label: 'n',
                isHighlighted: isNormal,
                onTap: onReset,
              ),
              const SizedBox(width: 6),

              // Botón -
              _buildRoundControlPill(
                label: '-',
                onTap: onDecrease,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoundControlPill({
    required String label,
    required VoidCallback onTap,
    bool isHighlighted = false,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        width: 44,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(20),
          border: isHighlighted
              ? Border.all(color: AppColors.primaryLilac, width: 1.8)
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w500,
            color: Colors.black,
          ),
        ),
      ),
    );
  }

  Widget _buildModePill({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        height: 42,
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(22),
          border: isSelected
              ? Border.all(color: AppColors.primaryLilac, width: 2.0)
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: Colors.black,
          ),
        ),
      ),
    );
  }
}