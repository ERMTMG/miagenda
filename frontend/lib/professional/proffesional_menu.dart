import 'package:flutter/material.dart';
import '../api/auth_service.dart';
import '../login.dart';

// Colores Sikkens
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); // lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class ProfessionalMenu extends StatefulWidget {
  const ProfessionalMenu({super.key});

  @override
  State<ProfessionalMenu> createState() => _ProfessionalMenuState();
}

class _ProfessionalMenuState extends State<ProfessionalMenu> {
  final AuthService _authService = AuthService();

  void _cerrarSesion() {
    _authService.logout();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
          (route) => false,
    );
  }

  Widget _buildMenuOptionPill({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.grey[300],
          foregroundColor: Colors.black87,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 28,
              color: Colors.black87,
            ),
            Expanded(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                  color: Colors.black87,
                ),
              ),
            ),
            // Espacio simétrico a la derecha para centrar el texto respecto al botón
            const SizedBox(width: 28),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        elevation: 0,
        leadingWidth: 90,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12.0, top: 6.0, bottom: 6.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
            const Icon(Icons.school, color: Colors.white, size: 32),
          ),
        ),
        title: const Text(
          'Menú de profesional',
          style: TextStyle(
            color: Colors.white,
            fontSize: 21,
            fontWeight: FontWeight.w400,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: IconButton(
              icon: const Icon(
                Icons.account_circle_outlined,
                color: Colors.black,
                size: 40,
              ),
              onPressed: () {},
            ),
          ),
        ],
      ),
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
                  _buildMenuOptionPill(
                    icon: Icons.event_available_outlined,
                    label: 'Acceso a agenda',
                    onTap: () {
                      // TODO: Conectar con la pantalla de agenda del profesional
                    },
                  ),
                  const SizedBox(height: 24),

                  // 2. Botón "Pasar lista"
                  _buildMenuOptionPill(
                    icon: Icons.check_box_outlined,
                    label: 'Pasar lista',
                    onTap: () {
                      // TODO: Conectar con la pantalla de pasar lista
                    },
                  ),
                  const SizedBox(height: 24),

                  // 3. Botón "Ver mis alumnos"
                  _buildMenuOptionPill(
                    icon: Icons.people_alt_outlined,
                    label: 'Ver mis alumnos',
                    onTap: () {
                      // TODO: Conectar con la pantalla de mis alumnos
                    },
                  ),

                  const Spacer(),

                  // Botón inferior "Cerrar Sesión"
                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton(
                      onPressed: _cerrarSesion,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: ICON_COLORS,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: const Text(
                        'Cerrar Sesión',
                        style: TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w400,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),

      // Pie de página Copyright
      bottomNavigationBar: Container(
        color: Colors.grey[300],
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: const Row(
          children: [
            Icon(Icons.copyright, size: 14, color: Colors.black87),
            SizedBox(width: 8),
            Text(
              'Copyright Seluvis, 2026',
              style: TextStyle(color: Colors.black87, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}