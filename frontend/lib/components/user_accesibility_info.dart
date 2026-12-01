import 'package:flutter/material.dart';
import '../api/auth_service.dart';
import '../api/student_config_service.dart';

class AccessibilityColorPalette {
  final int id;
  final String apiColorName; // 'purple' | 'blue' | 'red' | 'green' | 'orange'
  final String name;
  final Color primaryColor;
  final Color softPillColor;
  final Color lightBackground;
  final Color darkBackground;
  final Color cardColorLight;
  final Color cardColorDark;

  const AccessibilityColorPalette({
    required this.id,
    required this.apiColorName,
    required this.name,
    required this.primaryColor,
    required this.softPillColor,
    required this.lightBackground,
    required this.darkBackground,
    required this.cardColorLight,
    required this.cardColorDark,
  });
}

class UserAccessibilityInfo extends ChangeNotifier {
  static final UserAccessibilityInfo _instance =
  UserAccessibilityInfo._internal();
  factory UserAccessibilityInfo() => _instance;
  UserAccessibilityInfo._internal();

  final AuthService _auth = AuthService();
  final StudentConfigService _taskManager = StudentConfigService();
  String? lastError;

  String? _cachedRole;

  static const double minButtonScale = 0.8;
  static const double maxButtonScale = 1.4;
  static const double defaultButtonScale = 1.0;

  static const double minFontScale = 0.8;
  static const double maxFontScale = 1.5;
  static const double defaultFontScale = 1.0;

  // Catálogo alineado 1 a 1 con los 5 themeColor permitidos por config.js
  static const List<AccessibilityColorPalette> availablePalettes = [
    // 0: purple (Seluvis Lila)
    AccessibilityColorPalette(
      id: 0,
      apiColorName: 'purple',
      name: 'Seluvis Lila',
      primaryColor: Color.fromRGBO(168, 101, 140, 1.0),
      softPillColor: Color.fromRGBO(201, 184, 194, 1.0),
      lightBackground: Color.fromRGBO(232, 227, 224, 1.0),
      darkBackground: Color(0xFF181619),
      cardColorLight: Color.fromRGBO(229, 224, 221, 1.0),
      cardColorDark: Color(0xFF2B272D),
    ),
    // 1: blue (Playa)
    AccessibilityColorPalette(
      id: 1,
      apiColorName: 'blue',
      name: 'Playa',
      primaryColor: Color(0xFF2B7A9E),
      softPillColor: Color(0xFFBFE0EE),
      lightBackground: Color(0xFFF6FBFE),
      darkBackground: Color(0xFF101D24),
      cardColorLight: Color(0xFFDCEBF2),
      cardColorDark: Color(0xFF1C2E38),
    ),
    // 2: red (Volcán)
    AccessibilityColorPalette(
      id: 2,
      apiColorName: 'red',
      name: 'Volcán',
      primaryColor: Color(0xFFB84A39),
      softPillColor: Color(0xFFF0C6BF),
      lightBackground: Color(0xFFFFF8F6),
      darkBackground: Color(0xFF211412),
      cardColorLight: Color(0xFFF2DFDC),
      cardColorDark: Color(0xFF33201D),
    ),
    // 3: green (Prado)
    AccessibilityColorPalette(
      id: 3,
      apiColorName: 'green',
      name: 'Prado',
      primaryColor: Color(0xFF4F8A3E),
      softPillColor: Color(0xFFC8E3C0),
      lightBackground: Color(0xFFF7FBF6),
      darkBackground: Color(0xFF131F11),
      cardColorLight: Color(0xFFDFECDC),
      cardColorDark: Color(0xFF20331D),
    ),
    // 4: orange (Sol / Alto contraste cálido)
    AccessibilityColorPalette(
      id: 4,
      apiColorName: 'orange',
      name: 'Sol',
      primaryColor: Color(0xFFD98200),
      softPillColor: Color(0xFFFFE0B2),
      lightBackground: Color(0xFFFFFBF5),
      darkBackground: Color(0xFF1F170D),
      cardColorLight: Color(0xFFF5E6D0),
      cardColorDark: Color(0xFF332614),
    ),
  ];

  // Estado principal
  double _buttonScale = defaultButtonScale;
  double _fontScale = defaultFontScale;
  bool _isDarkMode = false;
  int _selectedPaletteIndex = 0;

  // Campos adicionales que también devuelve /api/student/config
  String _representationMode = 'pictogram'; // 'txt' | 'pictogram' | 'audio'
  String _taskTimeView = 'progressbar'; // 'timer' | 'progressbar' | 'none'
  int _buttonPosition = 0;

  bool get isStudent {
    if (!_auth.estaLogueado) {
      _cachedRole = null;
      return false;
    }
    if (_cachedRole == null) {
      _refreshRoleFromApi();
      return false;
    }
    return _cachedRole == 'student';
  }

  Future<void> _refreshRoleFromApi() async {
    final String? role = await _auth.obtenerRolUsuario();
    if (role != null && role != _cachedRole) {
      _cachedRole = role.toLowerCase();
      notifyListeners();
    }
  }

  double get buttonScale => isStudent ? _buttonScale : defaultButtonScale;
  double get fontScale => isStudent ? _fontScale : defaultFontScale;
  bool get isDarkMode => isStudent ? _isDarkMode : false;
  int get selectedPaletteIndex => isStudent ? _selectedPaletteIndex : 0;
  String get representationMode => _representationMode;
  String get taskTimeView => _taskTimeView;
  int get buttonPosition => _buttonPosition;

  AccessibilityColorPalette get currentPalette => isStudent
      ? availablePalettes[
  _selectedPaletteIndex.clamp(0, availablePalettes.length - 1)]
      : availablePalettes.first;

  Color get primaryColor => currentPalette.primaryColor;
  Color get softPillColor => currentPalette.softPillColor;
  Color get backgroundColor => isDarkMode
      ? currentPalette.darkBackground
      : currentPalette.lightBackground;
  Color get cardColor =>
      isDarkMode ? currentPalette.cardColorDark : currentPalette.cardColorLight;
  Color get textColor => isDarkMode ? Colors.white : Colors.black87;

  // --- CONVERSORES ENTRE ESCALAS FLUTTER Y ENUMS DE LA API ---

  static double apiSizeToScale(String? size) {
    switch (size) {
      case 'xs':
        return 0.80;
      case 's':
        return 0.88;
      case 'm':
        return 1.00;
      case 'l':
        return 1.22;
      case 'xl':
        return 1.38;
      default:
        return 1.00;
    }
  }

  static String scaleToApiSize(double scale) {
    if (scale <= 0.83) return 'xs';
    if (scale <= 0.94) return 's';
    if (scale <= 1.11) return 'm';
    if (scale <= 1.30) return 'l';
    return 'xl';
  }

  static int apiColorToPaletteIndex(String? themeColor) {
    if (themeColor == null) return 0;
    final int idx = availablePalettes.indexWhere(
          (p) => p.apiColorName == themeColor.toLowerCase(),
    );
    return idx >= 0 ? idx : 0;
  }

  // --- CARGA Y GUARDADO CON LA API ---

  Future<bool> loadFromApi() async {
    final String? role = await _auth.obtenerRolUsuario();
    _cachedRole = role?.toLowerCase();

    if (_cachedRole != 'student') {
      notifyListeners();
      return false;
    }

    final bool ok = await _taskManager.getConfig();
    lastError = _taskManager.lastError;
    if (!ok) return false;

    applyApiConfig(_taskManager.configActual);
    return true;
  }

  void applyApiConfig(Map<String, dynamic> data) {
    final dynamic rawFont = data['fontSize'] ?? data['font_size'];
    final dynamic rawButton = data['buttonSize'] ?? data['button_size'];
    final dynamic rawTheme = data['theme'];
    final dynamic rawThemeColor = data['themeColor'] ?? data['theme_color'];
    final dynamic rawRep =
        data['representationMode'] ?? data['representation_mode'];
    final dynamic rawTimeView =
        data['taskTimeView'] ?? data['task_time_view'];
    final dynamic rawBtnPos =
        data['buttonPosition'] ?? data['button_position'];

    if (rawFont is String) _fontScale = apiSizeToScale(rawFont);
    if (rawButton is String) _buttonScale = apiSizeToScale(rawButton);
    if (rawTheme is String) _isDarkMode = rawTheme == 'dark';
    if (rawThemeColor is String) {
      _selectedPaletteIndex = apiColorToPaletteIndex(rawThemeColor);
    }
    if (rawRep is String) _representationMode = rawRep;
    if (rawTimeView is String) _taskTimeView = rawTimeView;
    if (rawBtnPos is int) _buttonPosition = rawBtnPos;

    notifyListeners();
  }

  Future<bool> setButtonScaleAndSave(double value) async {
    final double prev = _buttonScale;
    setButtonScale(value);

    final bool ok = await _taskManager.updateConfig({
      'buttonSize': scaleToApiSize(_buttonScale),
    });
    lastError = _taskManager.lastError;
    if (!ok) {
      _buttonScale = prev;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> setFontScaleAndSave(double value) async {
    final double prev = _fontScale;
    setFontScale(value);

    final bool ok = await _taskManager.updateConfig({
      'fontSize': scaleToApiSize(_fontScale),
    });
    lastError = _taskManager.lastError;
    if (!ok) {
      _fontScale = prev;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> setDarkModeAndSave(bool isDark) async {
    final bool prev = _isDarkMode;
    setDarkMode(isDark);

    final bool ok = await _taskManager.updateConfig({
      'theme': isDark ? 'dark' : 'light',
    });
    lastError = _taskManager.lastError;
    if (!ok) {
      _isDarkMode = prev;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> setColorPaletteAndSave(int index) async {
    final int prev = _selectedPaletteIndex;
    setColorPalette(index);

    final bool ok = await _taskManager.updateConfig({
      'themeColor': currentPalette.apiColorName,
    });
    lastError = _taskManager.lastError;
    if (!ok) {
      _selectedPaletteIndex = prev;
      notifyListeners();
    }
    return ok;
  }

  // --- SETTERS LOCALES ---

  void setButtonScale(double value) {
    final double clamped = value.clamp(minButtonScale, maxButtonScale);
    if ((_buttonScale - clamped).abs() > 0.001) {
      _buttonScale = clamped;
      notifyListeners();
    }
  }

  void setFontScale(double value) {
    final double clamped = value.clamp(minFontScale, maxFontScale);
    if ((_fontScale - clamped).abs() > 0.001) {
      _fontScale = clamped;
      notifyListeners();
    }
  }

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

  void resetAll() {
    _cachedRole = null;
    _buttonScale = defaultButtonScale;
    _fontScale = defaultFontScale;
    _isDarkMode = false;
    _selectedPaletteIndex = 0;
    _representationMode = 'pictogram';
    _taskTimeView = 'progressbar';
    _buttonPosition = 0;
    lastError = null;
    notifyListeners();
  }
}