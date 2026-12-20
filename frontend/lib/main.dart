import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'api/auth_service.dart';
import 'components/error_window.dart';
import 'components/user_accesibility_info.dart';
import 'select_my_class.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    _ErrorNavigator.open(
      errorMessage: 'Se ha producido un fallo al mostrar la pantalla.',
      pictogramId: 38264,
    );
  };

  ui.PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    _ErrorNavigator.open(
      errorMessage: 'Ha ocurrido un error inesperado en la aplicación.',
      pictogramId: 38264,
    );
    return true;
  };

  runApp(const SeluvisApp());
}

class _ErrorNavigator {
  static final GlobalKey<NavigatorState> navigatorKey =
  GlobalKey<NavigatorState>();
  static bool _isShowingError = false;

  static void open({
    required String errorMessage,
    required int pictogramId,
  }) {
    if (_isShowingError) return;
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;

    _isShowingError = true;
    navigator
        .push(
      MaterialPageRoute(
        builder: (_) => ErrorWindow(
          errorMessage: errorMessage,
          pictogramId: pictogramId,
          onBack: () {
            _isShowingError = false;
            if (navigator.canPop()) {
              navigator.pop();
            }
          },
        ),
      ),
    )
        .whenComplete(() {
      _isShowingError = false;
    });
  }
}

class SeluvisApp extends StatefulWidget {
  const SeluvisApp({super.key});

  @override
  State<SeluvisApp> createState() => _SeluvisAppState();
}

class _SeluvisAppState extends State<SeluvisApp> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();

  @override
  void initState() {
    super.initState();
    // Si ya hay sesión activa (p. ej. tras un Hot Restart), trae la config de la API
    if (AuthService().cookie != null) {
      _accessibilityInfo.loadFromApi();
    }

    ErrorWidget.builder = (FlutterErrorDetails details) {
      return ErrorWindow(
        errorMessage: 'No se pudo cargar este contenido.',
        pictogramId: 38264,
        onBack: () {
          final navigator = _ErrorNavigator.navigatorKey.currentState;
          if (navigator != null && navigator.canPop()) {
            navigator.pop();
          }
        },
      );
    };
  }

  ThemeData _buildTheme({required bool isDark}) {
    final palette = _accessibilityInfo.currentPalette;
    final Color primary = palette.primaryColor;
    final Color softPill = palette.softPillColor;
    final Color bg = isDark ? palette.darkBackground : palette.lightBackground;
    final Color cardBg =
    isDark ? palette.cardColorDark : palette.cardColorLight;
    final Color textCol = isDark ? Colors.white : Colors.black87;
    final double btnScale = _accessibilityInfo.buttonScale;

    final ButtonStyle scaledButtonStyle = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(Size(0, 48 * btnScale)),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: 16 * btnScale,
          vertical: 10 * btnScale,
        ),
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,

      // themeColor de la API ('purple' | 'blue' | 'red' | 'green' | 'orange')
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondaryContainer: softPill,
        surface: cardBg,
        brightness: isDark ? Brightness.dark : Brightness.light,
      ),
      scaffoldBackgroundColor: bg,
      cardColor: cardBg,
      appBarTheme: AppBarTheme(
        backgroundColor: primary,
        foregroundColor: isDark ? Colors.white : Colors.black,
        elevation: 0,
      ),

      // buttonSize de la API ('xs' | 's' | 'm' | 'l' | 'xl') propagado a los botones
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
        ).merge(scaledButtonStyle),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textCol,
          side: BorderSide(color: primary),
        ).merge(scaledButtonStyle),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
        ).merge(scaledButtonStyle),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          iconSize: 24 * btnScale,
          minimumSize: Size(44 * btnScale, 44 * btnScale),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        return MaterialApp(
          navigatorKey: _ErrorNavigator.navigatorKey,
          title: 'Seluvis',
          debugShowCheckedModeBanner: false,

          // theme de la API ('light' | 'dark') + themeColor + buttonSize
          theme: _buildTheme(isDark: false),
          darkTheme: _buildTheme(isDark: true),
          themeMode: _accessibilityInfo.isDarkMode
              ? ThemeMode.dark
              : ThemeMode.light,

          // fontSize de la API ('xs' | 's' | 'm' | 'l' | 'xl') aplicado globalmente
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(_accessibilityInfo.fontScale),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },

          home: const SelectMyClassPage(),
        );
      },
    );
  }
}