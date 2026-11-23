import 'package:flutter/material.dart';
import 'package:frontend/professional/view_class_and_students.dart';
import '../components/custom_app_bar.dart';
import '../components/menu_option_pill.dart';
import '../components/logout_button.dart';


class ProfessionalMenu extends StatelessWidget {
  const ProfessionalMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SeluvisAppBar(title: 'Menú de profesional'),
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
                      // TODO: Conectar con la pantalla de agenda del profesional
                    },
                  ),
                  const SizedBox(height: 24),

                  // 2. Botón "Pasar lista"
                  MenuOptionPill(
                    icon: Icons.check_box_outlined,
                    label: 'Pasar lista',
                    onTap: () {
                      // TODO: Conectar con la pantalla de pasar lista
                    },
                  ),
                  const SizedBox(height: 24),

                  // 3. Botón "Ver mis alumnos"
                  MenuOptionPill(
                    icon: Icons.people_alt_outlined,
                    label: 'Ver mis alumnos',
                    onTap: () {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const ViewClassAndStudentsPage(),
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