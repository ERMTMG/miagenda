import 'package:flutter/material.dart';
import 'package:frontend/accesible_login.dart';
import 'components/user_accesibility_info.dart';
// importa tu página inicial...

void main() {
  runApp(const SeluvisApp());
}

class SeluvisApp extends StatelessWidget {
  const SeluvisApp({super.key});

  @override
  Widget build(BuildContext context) {
    final accessibilityInfo = UserAccessibilityInfo();

    return ListenableBuilder(
      listenable: accessibilityInfo,
      builder: (context, _) {
        final primary = accessibilityInfo.primaryColor;
        final isDark = accessibilityInfo.isDarkMode;

        return MaterialApp(
          title: 'Seluvis',
          debugShowCheckedModeBanner: false,

          // 1. Aquí se conecta el color único con toda la paleta nativa de Flutter
          theme: ThemeData(
            useMaterial3: true,
            brightness: isDark ? Brightness.dark : Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: primary,
              primary: primary,
              brightness: isDark ? Brightness.dark : Brightness.light,
            ),
            scaffoldBackgroundColor: accessibilityInfo.backgroundColor,
            appBarTheme: AppBarTheme(
              backgroundColor: primary,
              foregroundColor: Colors.white,
            ),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
              ),
            ),
          ),

          // 2. Bonus: aplica también el tamaño de letra globalmente en toda la app
          builder: (context, child) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(accessibilityInfo.fontScale),
              ),
              child: child!,
            );
          },

          home: const AccessibleLoginPage(), // Cambia esto por tu Home
        );
      },
    );
  }
}