import 'package:flutter/material.dart';
import 'accesible_login.dart';
import 'components/user_accesibility_info.dart'; // Ajusta la ruta si lo tienes en otra carpeta

//En el documento de accesibilidad los colores no estan en rgb sino en paleta sikkens (o como se llame lo de la pintura)
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); //lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final accessibilityInfo = UserAccessibilityInfo();

    return ListenableBuilder(
      listenable: accessibilityInfo,
      builder: (context, _) {
        final bool isDark = accessibilityInfo.isDarkMode;
        final Color seedColor = accessibilityInfo.primaryColor;

        return MaterialApp(
          title: 'Seluvis',
          debugShowCheckedModeBanner: false,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            scaffoldBackgroundColor: accessibilityInfo.backgroundColor,
            colorScheme: ColorScheme.fromSeed(
              seedColor: seedColor,
              brightness: Brightness.light,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            scaffoldBackgroundColor: accessibilityInfo.backgroundColor,
            colorScheme: ColorScheme.fromSeed(
              seedColor: seedColor,
              brightness: Brightness.dark,
            ),
          ),
          // Aplica el escalado global de texto en todas las pantallas
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            // Limitamos el escalado efectivo entre 0.85 y 1.25 para evitar overflows en filas
            final double safeScale = accessibilityInfo.fontScale.clamp(0.85, 1.25);
            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: TextScaler.linear(safeScale),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: const AccessibleLoginPage(),
        );
      },
    );
  }
}