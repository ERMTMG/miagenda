import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Modelo que define cada paleta de colores seleccionable en el menú de accesibilidad
class AccessibilityColorPalette {
  final int id;
  final String name;
  final Color primaryColor;
  final Color softPillColor;
  final Color lightBackground;
  final Color darkBackground;
  final Color cardColorLight;
  final Color cardColorDark;

  const AccessibilityColorPalette({
    required this.id,
    required this.name,
    required this.primaryColor,
    required this.softPillColor,
    required this.lightBackground,
    required this.darkBackground,
    required this.cardColorLight,
    required this.cardColorDark,
  });
}

/// Estado global de accesibilidad del usuario (tamaño de botón, texto y paleta de colores)
class UserAccessibilityInfo extends ChangeNotifier {
  // Singleton para acceder desde cualquier vista sin complicarse
  static final UserAccessibilityInfo _instance = UserAccessibilityInfo._internal();
  factory UserAccessibilityInfo() => _instance;
  UserAccessibilityInfo._internal();

  // Límites y valores por defecto ('n' = 1.0)
  static const double minButtonScale = 0.8;
  static const double maxButtonScale = 1.4;
  static const double defaultButtonScale = 1.0;

  static const double minFontScale = 0.8;
  static const double maxFontScale = 1.5;
  static const double defaultFontScale = 1.0;

  // Catálogo de las 8 paletas (las 4 temáticas del menú + 4 adicionales)
  static const List<AccessibilityColorPalette> availablePalettes = [
    // 0: Por defecto Seluvis (Hada / Lila)
    AccessibilityColorPalette(
      id: 0,
      name: 'Seluvis Lila',
      primaryColor: AppColors.primaryLilac,
      softPillColor: AppColors.softLilacPill,
      lightBackground: Colors.white,
      darkBackground: Color(0xFF181619),
      cardColorLight: Color(0xFFE0E0E0),
      cardColorDark: Color(0xFF2B272D),
    ),
    // 1: Playa / Mar
    AccessibilityColorPalette(
      id: 1,
      name: 'Playa',
      primaryColor: Color(0xFF2B7A9E),
      softPillColor: Color(0xFFBFE0EE),
      lightBackground: Color(0xFFF6FBFE),
      darkBackground: Color(0xFF101D24),
      cardColorLight: Color(0xFFDCEBF2),
      cardColorDark: Color(0xFF1C2E38),
    ),
    // 2: Volcán / Cálido
    AccessibilityColorPalette(
      id: 2,
      name: 'Volcán',
      primaryColor: Color(0xFFB84A39),
      softPillColor: Color(0xFFF0C6BF),
      lightBackground: Color(0xFFFFF8F6),
      darkBackground: Color(0xFF211412),
      cardColorLight: Color(0xFFF2DFDC),
      cardColorDark: Color(0xFF33201D),
    ),
    // 3: Prado / Naturaleza
    AccessibilityColorPalette(
      id: 3,
      name: 'Prado',
      primaryColor: Color(0xFF4F8A3E),
      softPillColor: Color(0xFFC8E3C0),
      lightBackground: Color(0xFFF7FBF6),
      darkBackground: Color(0xFF131F11),
      cardColorLight: Color(0xFFDFECDC),
      cardColorDark: Color(0xFF20331D),
    ),
    // 4: Alto contraste Amarillo/Negro
    AccessibilityColorPalette(
      id: 4,
      name: 'Alto contraste',
      primaryColor: Color(0xFFD99B00),
      softPillColor: Color(0xFFFFE7A3),
      lightBackground: Colors.white,
      darkBackground: Colors.black,
      cardColorLight: Color(0xFFF2F2F2),
      cardColorDark: Color(0xFF1E1E1E),
    ),
    // 5: Lavanda suave
    AccessibilityColorPalette(
      id: 5,
      name: 'Lavanda',
      primaryColor: Color(0xFF7B61A8),
      softPillColor: Color(0xFFDAD0EB),
      lightBackground: Color(0xFFFAF8FD),
      darkBackground: Color(0xFF181421),
      cardColorLight: Color(0xFFE7E2F0),
      cardColorDark: Color(0xFF272136),
    ),
    // 6: Arena / Tierra
    AccessibilityColorPalette(
      id: 6,
      name: 'Arena',
      primaryColor: Color(0xFF8C6D46),
      softPillColor: Color(0xFFE6D7C3),
      lightBackground: Color(0xFFFCF9F5),
      darkBackground: Color(0xFF1F1A14),
      cardColorLight: Color(0xFFEDE4D8),
      cardColorDark: Color(0xFF302920),
    ),
    // 7: Azul Noche
    AccessibilityColorPalette(
      id: 7,
      name: 'Azul Noche',
      primaryColor: Color(0xFF3B5998),
      softPillColor: Color(0xFFC7D4EE),
      lightBackground: Color(0xFFF7F9FC),
      darkBackground: Color(0xFF111622),
      cardColorLight: Color(0xFFDFE5F2),
      cardColorDark: Color(0xFF1D2538),
    ),
  ];

  // Campos privados del estado actual
  double _buttonScale = defaultButtonScale;
  double _fontScale = defaultFontScale;
  bool _isDarkMode = false;
  int _selectedPaletteIndex = 0;

  // Getters públicos
  double get buttonScale => _buttonScale;
  double get fontScale => _fontScale;
  bool get isDarkMode => _isDarkMode;
  int get selectedPaletteIndex => _selectedPaletteIndex;

  AccessibilityColorPalette get currentPalette =>
      availablePalettes[_selectedPaletteIndex.clamp(0, availablePalettes.length - 1)];

  // Colores resueltos listos para usar en cualquier widget
  Color get primaryColor => currentPalette.primaryColor;
  Color get softPillColor => currentPalette.softPillColor;
  Color get backgroundColor =>
      _isDarkMode ? currentPalette.darkBackground : currentPalette.lightBackground;
  Color get cardColor =>
      _isDarkMode ? currentPalette.cardColorDark : currentPalette.cardColorLight;
  Color get textColor => _isDarkMode ? Colors.white : Colors.black87;

  // --- MÉTODOS DE ACTUALIZACIÓN DESDE EL MENÚ DE ACCESIBILIDAD ---

  void setButtonScale(double value) {
    final double clamped = value.clamp(minButtonScale, maxButtonScale);
    if ((_buttonScale - clamped).abs() > 0.001) {
      _buttonScale = clamped;
      notifyListeners();
    }
  }

  void increaseButtonScale([double step = 0.1]) => setButtonScale(_buttonScale + step);
  void decreaseButtonScale([double step = 0.1]) => setButtonScale(_buttonScale - step);
  void resetButtonScale() => setButtonScale(defaultButtonScale);

  void setFontScale(double value) {
    final double clamped = value.clamp(minFontScale, maxFontScale);
    if ((_fontScale - clamped).abs() > 0.001) {
      _fontScale = clamped;
      notifyListeners();
    }
  }

  void increaseFontScale([double step = 0.1]) => setFontScale(_fontScale + step);
  void decreaseFontScale([double step = 0.1]) => setFontScale(_fontScale - step);
  void resetFontScale() => setFontScale(defaultFontScale);

  void setDarkMode(bool isDark) {
    if (_isDarkMode != isDark) {
      _isDarkMode = isDark;
      notifyListeners();
    }
  }

  void setColorPalette(int index) {
    final int safeIndex = index.clamp(0, availablePalettes.length - 1);
    if (_selectedPaletteIndex != safeIndex) {
      _selectedPaletteIndex = safeIndex;
      notifyListeners();
    }
  }

  /// Actualización en bloque (por ejemplo al pulsar "Guardar" o al cargar datos del usuario)
  void updateAll({
    double? buttonScale,
    double? fontScale,
    bool? isDarkMode,
    int? paletteIndex,
  }) {
    if (buttonScale != null) {
      _buttonScale = buttonScale.clamp(minButtonScale, maxButtonScale);
    }
    if (fontScale != null) {
      _fontScale = fontScale.clamp(minFontScale, maxFontScale);
    }
    if (isDarkMode != null) {
      _isDarkMode = isDarkMode;
    }
    if (paletteIndex != null) {
      _selectedPaletteIndex = paletteIndex.clamp(0, availablePalettes.length - 1);
    }
    notifyListeners();
  }

  /// Restablece toda la configuración a los valores originales
  void resetAll() {
    _buttonScale = defaultButtonScale;
    _fontScale = defaultFontScale;
    _isDarkMode = false;
    _selectedPaletteIndex = 0;
    notifyListeners();
  }

  // --- SERIALIZACIÓN (lista para cuando conectéis la API o SharedPreferences) ---

  Map<String, dynamic> toJson() {
    return {
      'buttonScale': _buttonScale,
      'fontScale': _fontScale,
      'isDarkMode': _isDarkMode,
      'paletteIndex': _selectedPaletteIndex,
    };
  }

  void loadFromJson(Map<String, dynamic> json) {
    updateAll(
      buttonScale: (json['buttonScale'] as num?)?.toDouble(),
      fontScale: (json['fontScale'] as num?)?.toDouble(),
      isDarkMode: json['isDarkMode'] as bool?,
      paletteIndex: (json['paletteIndex'] as num?)?.toInt(),
    );
  }
}