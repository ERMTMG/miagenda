import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../components/user_accesibility_info.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';

class AccessibilityMenuPage extends StatefulWidget {
  const AccessibilityMenuPage({super.key});

  @override
  State<AccessibilityMenuPage> createState() => _AccessibilityMenuPageState();
}

class _AccessibilityMenuPageState extends State<AccessibilityMenuPage> {
  final ArasaacService _arasaacService = ArasaacService();
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();

  // 5 niveles predefinidos de tamaño para botón y letra
  static const List _sizeLevels = [
  {'label': 'XS', 'scale': 0.85},
  {'label': 'S', 'scale': 0.92},
  {'label': 'N', 'scale': 1.0},
  {'label': 'L', 'scale': 1.15},
  {'label': 'XL', 'scale': 1.3},
  ];

  // Pictogramas de ARASAAC para los bloques de personalización
  ArasaacPictogram? _pictoTamano;
  ArasaacPictogram? _pictoBoton;
  ArasaacPictogram? _pictoLetra;
  ArasaacPictogram? _pictoColores;

  // Pictogramas de los 8 huecos de temas de colores (los 4 primeros del wireframe + 4 huecos extra)
  final List<String> _themeKeywords = [
    'hada',   // Índice 0: Seluvis Lila (por defecto)
    'playa',  // Índice 1: Playa / Mar
    'volcán', // Índice 2: Volcán / Cálido
    'prado',  // Índice 3: Prado / Naturaleza
  ];
  final List<ArasaacPictogram?> _themePictograms = List.filled(8, null);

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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color softPill = _accessibilityInfo.softPillColor;
        final Color primary = _accessibilityInfo.primaryColor;
        final Color cardBg = _accessibilityInfo.cardColor;
        final Color textCol = _accessibilityInfo.textColor;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Personalización',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. BLOQUE: TAMAÑO DE BOTÓN (5 opciones)
                  _buildScaleControlCard(
                    title: 'Tamaño de botón',
                    secondPictogram: _pictoBoton,
                    fallbackSecondIcon: Icons.radio_button_checked,
                    currentScale: _accessibilityInfo.buttonScale,
                    softPillColor: softPill,
                    cardColor: cardBg,
                    primaryColor: primary,
                    textColor: textCol,
                    onSelectScale: (scale) => _accessibilityInfo.setButtonScale(scale),
                  ),

                  const SizedBox(height: 16),

                  // 2. BLOQUE: TAMAÑO DE LETRA (5 opciones)
                  _buildScaleControlCard(
                    title: 'Tamaño de letra',
                    secondPictogram: _pictoLetra,
                    fallbackSecondIcon: Icons.text_fields_rounded,
                    currentScale: _accessibilityInfo.fontScale,
                    softPillColor: softPill,
                    cardColor: cardBg,
                    primaryColor: primary,
                    textColor: textCol,
                    onSelectScale: (scale) => _accessibilityInfo.setFontScale(scale),
                  ),

                  const SizedBox(height: 16),

                  // 3. BLOQUE: MODO CLARO / MODO OSCURO
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: softPill,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildModePill(
                            label: 'Modo claro',
                            isSelected: !_accessibilityInfo.isDarkMode,
                            cardColor: cardBg,
                            primaryColor: primary,
                            textColor: textCol,
                            onTap: () => _accessibilityInfo.setDarkMode(false),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildModePill(
                            label: 'Modo oscuro',
                            isSelected: _accessibilityInfo.isDarkMode,
                            cardColor: cardBg,
                            primaryColor: primary,
                            textColor: textCol,
                            onTap: () => _accessibilityInfo.setDarkMode(true),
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
                      color: softPill,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_pictoColores != null)
                                Image.network(
                                  _pictoColores!.imageUrl,
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => Icon(
                                    Icons.palette_outlined,
                                    size: 36,
                                    color: textCol,
                                  ),
                                )
                              else
                                Icon(
                                  Icons.palette_outlined,
                                  size: 36,
                                  color: textCol,
                                ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  'Temas de colores',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w400,
                                    color: textCol,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: UserAccessibilityInfo.availablePalettes.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.95,
                          ),
                          itemBuilder: (context, index) {
                            final picto = _themePictograms[index];
                            final palette = UserAccessibilityInfo.availablePalettes[index];
                            final bool isSelected =
                                _accessibilityInfo.selectedPaletteIndex == index;

                            return GestureDetector(
                              onTap: () => _accessibilityInfo.setColorPalette(index),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: cardBg,
                                  borderRadius: BorderRadius.circular(8),
                                  border: isSelected
                                      ? Border.all(
                                    color: primary,
                                    width: 3.0,
                                  )
                                      : Border.all(
                                    color: Colors.transparent,
                                    width: 3.0,
                                  ),
                                ),
                                child: picto != null
                                    ? Image.network(
                                  picto.imageUrl,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) =>
                                      _buildPaletteColorPreview(palette),
                                )
                                    : _buildPaletteColorPreview(palette),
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
            color: cardBg,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Icon(Icons.copyright, size: 14, color: textCol),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Copyright Seluvis, 2026',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: textCol, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPaletteColorPreview(AccessibilityColorPalette palette) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: palette.primaryColor,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black26, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          palette.name,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w500,
            color: _accessibilityInfo.textColor,
          ),
        ),
      ],
    );
  }

  Widget _buildScaleControlCard({
    required String title,
    required ArasaacPictogram? secondPictogram,
    required IconData fallbackSecondIcon,
    required double currentScale,
    required Color softPillColor,
    required Color cardColor,
    required Color primaryColor,
    required Color textColor,
    required ValueChanged<double> onSelectScale,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: BoxDecoration(
        color: softPillColor,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabecera con título + píldora de pictogramas ARASAAC
          Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 4.0),
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w400,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                height: 48,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_pictoTamano != null)
                      Image.network(
                        _pictoTamano!.imageUrl,
                        width: 34,
                        height: 34,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.photo_size_select_small,
                          size: 28,
                          color: Colors.red,
                        ),
                      )
                    else
                      const Icon(
                        Icons.photo_size_select_small,
                        size: 28,
                        color: Colors.red,
                      ),
                    const SizedBox(width: 8),
                    if (secondPictogram != null)
                      Image.network(
                        secondPictogram.imageUrl,
                        width: 34,
                        height: 34,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Icon(
                          fallbackSecondIcon,
                          size: 30,
                          color: textColor,
                        ),
                      )
                    else
                      Icon(
                        fallbackSecondIcon,
                        size: 30,
                        color: textColor,
                      ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Fila con los 5 selectores de tamaño (XS, S, N, L, XL)
          Row(
            children: List.generate(_sizeLevels.length, (index) {
              final level = _sizeLevels[index];
              final String label = level['label'] as String;
              final double scaleValue = level['scale'] as double;
              final bool isSelected = (currentScale - scaleValue).abs() < 0.03;

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    left: index == 0 ? 0 : 3,
                    right: index == _sizeLevels.length - 1 ? 0 : 3,
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => onSelectScale(scaleValue),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      constraints: BoxConstraints(
                        minHeight: 38 * _accessibilityInfo.buttonScale,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                      decoration: BoxDecoration(
                        color: isSelected ? primaryColor : cardColor,
                        borderRadius: BorderRadius.circular(18),
                        border: isSelected
                            ? Border.all(color: Colors.black87, width: 1.5)
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected ? Colors.white : textColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildModePill({
    required String label,
    required bool isSelected,
    required Color cardColor,
    required Color primaryColor,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(
          minHeight: 42 * _accessibilityInfo.buttonScale,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(22),
          border: isSelected
              ? Border.all(color: primaryColor, width: 2.2)
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: textColor,
          ),
        ),
      ),
    );
  }
}