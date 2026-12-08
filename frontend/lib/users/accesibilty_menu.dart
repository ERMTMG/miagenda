import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../api/student_config_service.dart';
import '../components/user_accesibility_info.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';

class AccessibilityMenuPage extends StatefulWidget {
  final int? targetStudentId;
  final String? targetStudentName;

  const AccessibilityMenuPage({
    super.key,
    this.targetStudentId,
    this.targetStudentName,
  });

  @override
  State<AccessibilityMenuPage> createState() => _AccessibilityMenuPageState();
}

class _AccessibilityMenuPageState extends State<AccessibilityMenuPage> {
  final ArasaacService _arasaacService = ArasaacService();
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final StudentConfigService _studentConfigService = StudentConfigService();

  bool _isLoadingStudentConfig = false;
  double _studentButtonScale = 1.0;
  double _studentFontScale = 1.0;
  bool _studentIsDarkMode = false;
  int _studentPaletteIndex = 0;

  bool get _isEditingManagedStudent => widget.targetStudentId != null;

  static const List<String> _apiThemeColors = [
    'purple',
    'blue',
    'red',
    'green',
    'orange',
  ];

  static const List _sizeLevels = [
  {'scale': 0.88, 'pillWidth': 48.0, 'pillHeight': 40.0, 'iconSize': 22.0},
  {'scale': 1.0, 'pillWidth': 60.0, 'pillHeight': 46.0, 'iconSize': 32.0},
  {'scale': 1.22, 'pillWidth': 72.0, 'pillHeight': 52.0, 'iconSize': 42.0},
  ];

  ArasaacPictogram? _pictoTamano;
  ArasaacPictogram? _pictoBoton;
  ArasaacPictogram? _pictoLetra;
  ArasaacPictogram? _pictoColores;

  final List<String> _themeKeywords = [
    'hada',   // 0: purple
    'playa',  // 1: blue
    'volcán', // 2: red
    'prado',  // 3: green
    'sol',    // 4: orange
  ];

  final List<ArasaacPictogram?> _themePictograms =
  List<ArasaacPictogram?>.filled(
    UserAccessibilityInfo.availablePalettes.length,
    null,
  );

  @override
  void initState() {
    super.initState();
    if (_isEditingManagedStudent) {
      _loadManagedStudentConfig();
    } else {
      _accessibilityInfo.loadFromApi();
    }
    _loadPictograms();
  }

  double _sizeTokenToScale(dynamic raw) {
    switch (raw?.toString()) {
      case 'xs':
      case 's':
        return 0.88;
      case 'l':
      case 'xl':
        return 1.22;
      case 'm':
      default:
        return 1.0;
    }
  }

  String _scaleToSizeToken(double scale) {
    if (scale < 0.94) return 's';
    if (scale > 1.10) return 'l';
    return 'm';
  }

  int _themeColorToIndex(dynamic raw) {
    final int idx = _apiThemeColors.indexOf(raw?.toString() ?? '');
    return idx >= 0 ? idx : 0;
  }

  String _indexToThemeColor(int index) {
    if (index >= 0 && index < _apiThemeColors.length) {
      return _apiThemeColors[index];
    }
    return 'purple';
  }

  Future<void> _loadManagedStudentConfig() async {
    setState(() => _isLoadingStudentConfig = true);

    final config = await _studentConfigService.getManagedStudentConfig(
      widget.targetStudentId!,
    );

    if (!mounted) return;
    setState(() {
      if (config != null) {
        _studentButtonScale = _sizeTokenToScale(config['buttonSize']);
        _studentFontScale = _sizeTokenToScale(config['fontSize']);
        _studentIsDarkMode = config['theme']?.toString() == 'dark';
        _studentPaletteIndex = _themeColorToIndex(config['themeColor']);
      }
      _isLoadingStudentConfig = false;
    });

    if (config == null && _studentConfigService.lastError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_studentConfigService.lastError!),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _updateManagedStudentSetting({
    required Map<String, dynamic> payload,
    required VoidCallback applyLocal,
    required VoidCallback revertLocal,
  }) async {
    setState(applyLocal);

    final bool ok = await _studentConfigService.updateManagedStudentConfig(
      widget.targetStudentId!,
      payload,
    );

    if (!ok && mounted) {
      setState(revertLocal);
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _studentConfigService.lastError ??
                'No se pudo guardar la configuración del alumno',
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _saveSetting(Future<bool> Function() action) async {
    final bool ok = await action();
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _accessibilityInfo.lastError ??
                'No se pudo guardar la configuración',
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 3),
        ),
      );
    }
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
    } catch (_) {}
  }

  void _onSelectButtonScale(double scale) {
    if (_isEditingManagedStudent) {
      final double prev = _studentButtonScale;
      _updateManagedStudentSetting(
        payload: {'buttonSize': _scaleToSizeToken(scale)},
        applyLocal: () => _studentButtonScale = scale,
        revertLocal: () => _studentButtonScale = prev,
      );
    } else {
      _saveSetting(() => _accessibilityInfo.setButtonScaleAndSave(scale));
    }
  }

  void _onSelectFontScale(double scale) {
    if (_isEditingManagedStudent) {
      final double prev = _studentFontScale;
      _updateManagedStudentSetting(
        payload: {'fontSize': _scaleToSizeToken(scale)},
        applyLocal: () => _studentFontScale = scale,
        revertLocal: () => _studentFontScale = prev,
      );
    } else {
      _saveSetting(() => _accessibilityInfo.setFontScaleAndSave(scale));
    }
  }

  void _onSelectDarkMode(bool isDark) {
    if (_isEditingManagedStudent) {
      final bool prev = _studentIsDarkMode;
      _updateManagedStudentSetting(
        payload: {'theme': isDark ? 'dark' : 'light'},
        applyLocal: () => _studentIsDarkMode = isDark,
        revertLocal: () => _studentIsDarkMode = prev,
      );
    } else {
      _saveSetting(() => _accessibilityInfo.setDarkModeAndSave(isDark));
    }
  }

  void _onSelectPalette(int index) {
    if (_isEditingManagedStudent) {
      final int prev = _studentPaletteIndex;
      _updateManagedStudentSetting(
        payload: {'themeColor': _indexToThemeColor(index)},
        applyLocal: () => _studentPaletteIndex = index,
        revertLocal: () => _studentPaletteIndex = prev,
      );
    } else {
      _saveSetting(() => _accessibilityInfo.setColorPaletteAndSave(index));
    }
  }

  @override
  Widget build(BuildContext context) {
    final String appBarTitle = (_isEditingManagedStudent &&
        widget.targetStudentName != null &&
        widget.targetStudentName!.trim().isNotEmpty)
        ? 'Personalización de ${widget.targetStudentName!.trim()}'
        : 'Personalización';

    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color softPill = _accessibilityInfo.softPillColor;
        final Color primary = _accessibilityInfo.primaryColor;
        final Color cardBg = _accessibilityInfo.cardColor;
        final Color textCol = _accessibilityInfo.textColor;

        final double activeButtonScale = _isEditingManagedStudent
            ? _studentButtonScale
            : _accessibilityInfo.buttonScale;
        final double activeFontScale = _isEditingManagedStudent
            ? _studentFontScale
            : _accessibilityInfo.fontScale;
        final bool activeIsDarkMode = _isEditingManagedStudent
            ? _studentIsDarkMode
            : _accessibilityInfo.isDarkMode;
        final int activePaletteIndex = _isEditingManagedStudent
            ? _studentPaletteIndex
            : _accessibilityInfo.selectedPaletteIndex;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: SeluvisAppBar(
            title: appBarTitle,
          ),
          body: SafeArea(
            child: _isLoadingStudentConfig
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 18.0,
                vertical: 14.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. TAMAÑO DE BOTÓN
                  _buildScaleControlCard(
                    title: 'Tamaño de boton',
                    secondPictogram: _pictoBoton,
                    fallbackSecondIcon: Icons.radio_button_checked,
                    currentScale: activeButtonScale,
                    softPillColor: softPill,
                    cardColor: cardBg,
                    primaryColor: primary,
                    textColor: textCol,
                    onSelectScale: (scale) =>
                        _onSelectButtonScale(scale as double),
                  ),

                  const SizedBox(height: 16),

                  // 2. TAMAÑO DE LETRA
                  _buildScaleControlCard(
                    title: 'Tamaño de letra',
                    secondPictogram: _pictoLetra,
                    fallbackSecondIcon: Icons.text_fields_rounded,
                    currentScale: activeFontScale,
                    softPillColor: softPill,
                    cardColor: cardBg,
                    primaryColor: primary,
                    textColor: textCol,
                    onSelectScale: (scale) =>
                        _onSelectFontScale(scale as double),
                  ),

                  const SizedBox(height: 16),

                  // 3. MODO CLARO / MODO OSCURO
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: softPill,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildModePill(
                            label: 'Modo claro',
                            icon: Icons.wb_sunny_outlined,
                            iconColor: const Color(0xFF283593),
                            isSelected: !activeIsDarkMode,
                            cardColor: cardBg,
                            primaryColor: primary,
                            textColor: textCol,
                            onTap: () => _onSelectDarkMode(false),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildModePill(
                            label: 'Modo oscuro',
                            icon: Icons.nightlight_round,
                            iconColor: const Color(0xFF3949AB),
                            isSelected: activeIsDarkMode,
                            cardColor: cardBg,
                            primaryColor: primary,
                            textColor: textCol,
                            onTap: () => _onSelectDarkMode(true),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 4. TEMAS DE COLORES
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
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
                          itemCount: UserAccessibilityInfo
                              .availablePalettes.length,
                          gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.95,
                          ),
                          itemBuilder: (context, index) {
                            final ArasaacPictogram? picto =
                            _themePictograms[index];
                            final palette = UserAccessibilityInfo
                                .availablePalettes[index];
                            final bool isSelected =
                                activePaletteIndex == index;

                            return GestureDetector(
                              onTap: () => _onSelectPalette(index),
                              child: AnimatedContainer(
                                duration:
                                const Duration(milliseconds: 150),
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  color: cardBg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: isSelected
                                      ? Border.all(
                                    color: primary,
                                    width: 3.0,
                                  )
                                      : Border.all(
                                    color: Colors.black12,
                                    width: 1.5,
                                  ),
                                  boxShadow: isSelected
                                      ? [
                                    BoxShadow(
                                      color: primary.withValues(
                                        alpha: 0.3,
                                      ),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                      : null,
                                ),
                                child: picto != null
                                    ? Image.network(
                                  picto.imageUrl,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) =>
                                      _buildPaletteColorPreview(
                                        palette,
                                      ),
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

                  const Align(
                    alignment: Alignment.centerLeft,
                    child: StandardBackButton(),
                  ),
                ],
              ),
            ),
          ),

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
    required ValueChanged onSelectScale,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: softPillColor,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                height: 60,
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                        width: 44,
                        height: 44,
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
                    const SizedBox(width: 6),
                    if (secondPictogram != null)
                      Image.network(
                        secondPictogram.imageUrl,
                        width: 44,
                        height: 44,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Icon(
                          fallbackSecondIcon,
                          size: 36,
                          color: textColor,
                        ),
                      )
                    else
                      Icon(
                        fallbackSecondIcon,
                        size: 36,
                        color: textColor,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: List.generate(_sizeLevels.length, (index) {
                    final level = _sizeLevels[index];
                    final double scaleValue = level['scale']!;
                    final double pillW = level['pillWidth']!;
                    final double pillH = level['pillHeight']!;
                    final double iconSz = level['iconSize']!;
                    final bool isSelected =
                        (currentScale - scaleValue).abs() < 0.05;

                    return Flexible(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(24),
                        onTap: () => onSelectScale(scaleValue),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          width: pillW,
                          height: pillH,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Color.alphaBlend(
                              primaryColor.withValues(alpha: 0.16),
                              cardColor,
                            )
                                : cardColor,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: isSelected
                                  ? primaryColor
                                  : Colors.black26,
                              width: isSelected ? 3.0 : 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isSelected
                                    ? primaryColor.withValues(alpha: 0.32)
                                    : Colors.black.withValues(alpha: 0.12),
                                blurRadius: isSelected ? 6 : 3,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: secondPictogram != null
                              ? Image.network(
                            secondPictogram.imageUrl,
                            width: iconSz,
                            height: iconSz,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Icon(
                              fallbackSecondIcon,
                              size: iconSz * 0.85,
                              color: textColor,
                            ),
                          )
                              : Icon(
                            fallbackSecondIcon,
                            size: iconSz * 0.85,
                            color: textColor,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 6.0),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w400,
                color: Colors.black,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModePill({
    required String label,
    required IconData icon,
    required Color iconColor,
    required bool isSelected,
    required Color cardColor,
    required Color primaryColor,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: BoxConstraints(
          minHeight: 46 * _accessibilityInfo.buttonScale,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? Color.alphaBlend(
            primaryColor.withValues(alpha: 0.16),
            cardColor,
          )
              : cardColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected ? primaryColor : Colors.black26,
            width: isSelected ? 3.0 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? primaryColor.withValues(alpha: 0.32)
                  : Colors.black.withValues(alpha: 0.12),
              blurRadius: isSelected ? 6 : 3,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 24, color: iconColor),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: textColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}