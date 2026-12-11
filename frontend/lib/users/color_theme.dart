import 'package:flutter/material.dart';
import 'package:frontend/components/forward_buttons.dart';
import '../api/arasaac_service.dart';
import '../api/student_config_service.dart';
import '../components/back_buttons.dart';
import '../components/custom_app_bar.dart';
import '../components/user_accesibility_info.dart';

class ColorThemePage extends StatefulWidget {
  final int? targetStudentId;
  final String? targetStudentName;

  const ColorThemePage({
    super.key,
    this.targetStudentId,
    this.targetStudentName,
  });

  @override
  State<ColorThemePage> createState() => _ColorThemePageState();
}

class _ColorThemePageState extends State<ColorThemePage> {
  final ArasaacService _arasaacService = ArasaacService();
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final StudentConfigService _studentConfigService = StudentConfigService();

  bool _isLoadingStudentConfig = false;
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

  final List<String> _themeKeywords = [
    'hada',
    'playa',
    'volcán',
    'campo',
    'sol',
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
        _studentIsDarkMode = config['theme']?.toString() == 'dark';
        _studentPaletteIndex = _themeColorToIndex(config['themeColor']);
      }
      _isLoadingStudentConfig = false;
    });
  }

  Future<void> _loadPictograms() async {
    try {
      final results = await Future.wait(
        _themeKeywords.map((word) => _arasaacService.searchPictograms(word)),
      );
      if (!mounted) return;
      setState(() {
        for (int i = 0; i < _themeKeywords.length; i++) {
          if (results[i].isNotEmpty) {
            _themePictograms[i] = results[i].first;
          }
        }
      });
    } catch (_) {}
  }

  void _onSelectDarkMode(bool isDark) {
    if (_isEditingManagedStudent) {
      final bool prev = _studentIsDarkMode;
      setState(() => _studentIsDarkMode = isDark);
      _studentConfigService
          .updateManagedStudentConfig(
        widget.targetStudentId!,
        {'theme': isDark ? 'dark' : 'light'},
      )
          .then((ok) {
        if (!ok && mounted) {
          setState(() => _studentIsDarkMode = prev);
        }
      });
    } else {
      _accessibilityInfo.setDarkModeAndSave(isDark);
    }
  }

  void _onSelectPalette(int index) {
    if (_isEditingManagedStudent) {
      final int prev = _studentPaletteIndex;
      setState(() => _studentPaletteIndex = index);
      _studentConfigService
          .updateManagedStudentConfig(
        widget.targetStudentId!,
        {'themeColor': _indexToThemeColor(index)},
      )
          .then((ok) {
        if (!ok && mounted) {
          setState(() => _studentPaletteIndex = prev);
        }
      });
    } else {
      _accessibilityInfo.setColorPaletteAndSave(index);
    }
  }

  void _finishAndReturnToProfile(BuildContext context) {
    int popsDone = 0;
    Navigator.of(context).popUntil((route) {
      if (route.settings.name == '/profile' || route.isFirst) {
        return true;
      }
      if (popsDone >= 3) {
        return true;
      }
      popsDone++;
      return false;
    });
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

        final bool activeIsDarkMode = _isEditingManagedStudent
            ? _studentIsDarkMode
            : _accessibilityInfo.isDarkMode;
        final int activePaletteIndex = _isEditingManagedStudent
            ? _studentPaletteIndex
            : _accessibilityInfo.selectedPaletteIndex;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: SeluvisAppBar(title: appBarTitle),
          body: SafeArea(
            child: _isLoadingStudentConfig
                ? const Center(child: CircularProgressIndicator())
                : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.visibility_outlined,
                              size: 46,
                              color: textCol,
                            ),
                            const SizedBox(width: 14),
                            Text(
                              'Cambiar aspecto',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w400,
                                color: textCol,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: softPill,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _buildModeButton(
                                  label: 'Modo claro',
                                  icon: Icons.wb_sunny_rounded,
                                  isSelected: !activeIsDarkMode,
                                  cardColor: cardBg,
                                  primaryColor: primary,
                                  textColor: textCol,
                                  onTap: () => _onSelectDarkMode(false),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildModeButton(
                                  label: 'Modo oscuro',
                                  icon: Icons.nightlight_round,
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
                        const SizedBox(height: 18),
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
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: cardBg,
                                  borderRadius: BorderRadius.circular(24),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                  MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.palette_outlined,
                                      size: 28,
                                      color: textCol,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'Temas de colores',
                                      style: TextStyle(
                                        fontSize: 17,
                                        color: textCol,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              GridView.builder(
                                shrinkWrap: true,
                                physics:
                                const NeverScrollableScrollPhysics(),
                                itemCount: UserAccessibilityInfo
                                    .availablePalettes.length,
                                gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 4,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 10,
                                  childAspectRatio: 0.95,
                                ),
                                itemBuilder: (context, index) {
                                  final picto = _themePictograms[index];
                                  final palette = UserAccessibilityInfo
                                      .availablePalettes[index];
                                  final bool isSelected =
                                      activePaletteIndex == index;

                                  return InkWell(
                                    borderRadius:
                                    BorderRadius.circular(12),
                                    onTap: () => _onSelectPalette(index),
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: cardBg,
                                        borderRadius:
                                        BorderRadius.circular(12),
                                        border: isSelected
                                            ? Border.all(
                                          color: primary,
                                          width: 3.0,
                                        )
                                            : null,
                                      ),
                                      child: picto != null
                                          ? Image.network(
                                        picto.imageUrl,
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) =>
                                            Icon(
                                              Icons.circle,
                                              color: palette.primaryColor,
                                            ),
                                      )
                                          : Icon(
                                        Icons.circle,
                                        color: palette.primaryColor,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const StandardBackButton(),
                      StandardForwardButton(
                        onPressed: () =>
                            _finishAndReturnToProfile(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: Container(
            color: cardBg,
            padding:
            const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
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

  Widget _buildModeButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required Color cardColor,
    required Color primaryColor,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(24),
          border: isSelected
              ? Border.all(color: primaryColor, width: 2.5)
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: textColor),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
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