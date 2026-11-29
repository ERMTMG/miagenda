//NO
import 'package:flutter/material.dart';
import '../components/custom_app_bar.dart';
import '../components/menu_option_pill.dart';
import '../components/logout_button.dart';
import 'view_child.dart';

class TutorMenu extends StatelessWidget {
  const TutorMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SeluvisAppBar(title: 'Menú de tutor'),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 24.0),
              child: Column(
                children: [
                  const SizedBox(height: 56),

                  // 1. Botón "Acceso a agenda"
                  MenuOptionPill(
                    icon: Icons.event_available_outlined,
                    label: 'Acceso a agenda',
                    onTap: () {
                      // TODO: Conectar con la pantalla de agenda del tutor
                    },
                  ),
                  const SizedBox(height: 24),

                  // 2. Botón "Ver mis tutelados"
                  MenuOptionPill(
                    icon: Icons.people_alt_outlined,
                    label: 'Ver mis tutelados',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const ViewChildPage(),
                        ),
                      );
                    },
                  ),

                  const Spacer(),

                  // Botón inferior "Cerrar Sesión"
                  const LogoutButton(),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}