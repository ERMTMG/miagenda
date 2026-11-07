import 'package:flutter/material.dart';
import 'package:frontend/AltaUsuario.dart';
import 'package:frontend/alta_clase.dart';
import 'package:frontend/alta_tarea.dart';
import 'login.dart';
import 'user_menu.dart';
import 'class_menu.dart';
import 'api/auth_service.dart';


//En el documento de accesibilidad los colores no estan en rgb sino en paleta sikkens (o como se llame lo de la pintura)
const ICON_COLORS = Color.fromRGBO(168, 101, 140,1.0); //lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class AdminMenu extends StatefulWidget {
  const AdminMenu({super.key});

  @override
  State<AdminMenu> createState() => _AdminMenuState();
}

class _AdminMenuState extends State<AdminMenu> {

  @override
  void initState() {
    super.initState();
    // Comprobamos la sesión justo al cargar la pantalla
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!AuthService().estaLogueado) {
        // Si no hay cookie en memoria, lo expulsamos al Login
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LoginPage()),
              (route) => false,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menú de Administración'),
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        //Añadir imagen logo
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.fill,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0), // Margen alrededor de la pantalla
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              //USUARIOS
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const UsersMenu(),
                    ),
                  );
                },
                icon: const Icon(Icons.people),
                label: const Text('Gestionar Usuarios'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ICON_COLORS,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              //CLASES
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ClassesMenu(),
                    ),
                  );
                },
                icon: const Icon(Icons.class_),
                label: const Text('Gestionar Clases'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ICON_COLORS,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 20), // Altura del botón
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              //DAR DE ALTA USUARIO
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddUserPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.upload),
                label: const Text('Dar de alta usuarios'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ICON_COLORS,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 20), // Altura del botón
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              //DAR DE ALTA CLASES
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddClassPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.upload),
                label: const Text('Dar de alta clases'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ICON_COLORS,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 20), // Altura del botón
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Dar alta tarea
              //DAR DE ALTA CLASES
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddTaskPage(),
                    ),
                  );
                },
                icon: const Icon(Icons.upload),
                label: const Text('Dar de alta tarea'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: ICON_COLORS,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 20), // Altura del botón
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              //CERRAR SESIÓN
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: ICON_COLORS,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  side: const BorderSide(
                    color: Colors.black, // Borde negro
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  // 1. Borramos la cookie de la memoria
                  AuthService().logout();

                  // 2. NAVIGATOR LLEVAA DEL MENU DE ADMIN AL LOGIN[cite: 5]
                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LoginPage(),
                    ),
                        (route) => false,
                  );
                },
                icon: const Icon(Icons.logout),
                label: const Text('Cerrar Sesión'),
              ),

            ],
          ),
        ),
      ),
    );
  }
}