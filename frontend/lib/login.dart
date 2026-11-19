import 'package:flutter/material.dart';
import 'accesible_login.dart';
import 'admin/admin_menu.dart';
import 'students/student_menu.dart';
import 'professional/proffesional_menu.dart';
import 'api/auth_service.dart';

//En el documento de accesibilidad los colores no estan en rgb sino en paleta sikkens (o como se llame lo de la pintura)
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); //lila (y7.27.43)
const int PASSWORD_MAX_LENGTH = 8;

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();

  //los controladores son para los inputs
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isPasswordVisible = false;

  //Conexión con la API
  final AuthService _authService = AuthService();

  //Libera memoria destruyendo los controladores
  @override
  void dispose() {
    _userController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  //Envia el formulario !!(FALTA LA API)
  void _submitForm() async {
    if (_formKey.currentState!.validate()) {

      // Muestra el SnackBar de información
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Entrando con ${_userController.text}...'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 1),
        ),
      );

      // Llamada real a la API
      final loginExitoso = await _authService.login(
        _userController.text.trim(),
        _passwordController.text.trim(),
      );

      // Verifica que el widget sigue montado en pantalla antes de navegar
      if (loginExitoso && mounted) {
        // Consultamos el perfil autenticado para conocer el tipo de usuario.
        final String? role = await _authService.obtenerRolUsuario();
        if (!mounted) return;

        final Widget menu;
        if (role == 'student') {
          menu = const StudentMenu();
        } else if (role == 'professional' || role == 'family-tutor') {
          menu = const ProfessionalMenu();
        } else {
          menu = const AdminMenu();
        }

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => menu),
        );
      } else if (mounted) {
        // Muestra un error si { success: false }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error: Usuario o contraseña incorrectos'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios'),
        backgroundColor: ICON_COLORS, //FONDO
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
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
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Center(
              //PARA FORMA DE TARJETA
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(32.0), // MARGEN PADDING
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          //ICONO
                          const Icon(
                            Icons.lock_outline_rounded,
                            size: 64,
                            color: ICON_COLORS,
                          ),
                          const SizedBox(height: 16),

                          //TITULO
                          const Text(
                            'Iniciar sesión',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                          const SizedBox(height: 20),

                          //CAMPO EMAIL
                          TextFormField(
                            controller: _userController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              hintText: 'Escribe tu nombre de usuario',
                              labelText: 'Usuario',
                              prefixIcon: const Icon(Icons.person),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'La contraseña esta vacia';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          //CAMPO CONTRASEÑA
                          TextFormField(
                            controller: _passwordController,
                            obscureText: !_isPasswordVisible,
                            decoration: InputDecoration(
                              hintText: 'Escribe tu contraseña',
                              labelText: 'Contraseña',
                              prefixIcon: const Icon(Icons.lock_clock_outlined),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _isPasswordVisible
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),
                                onPressed: () {
                                  setState(() {
                                    _isPasswordVisible = !_isPasswordVisible;
                                  });
                                },
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'La constraseña está vacia';
                              }
                              if (value.length < PASSWORD_MAX_LENGTH) {
                                return 'Mínimo $PASSWORD_MAX_LENGTH caracteres';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 24),

                          // Botón con icono de accesibilidad para navegar a AccessibleLoginPage
                          InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const AccessibleLoginPage(),
                                ),
                              );
                            },
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8.0),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.accessibility,
                                    size: 64,
                                    color: ICON_COLORS,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'Ir a login accesible',
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // LOGIN
                          ElevatedButton(
                            onPressed: _submitForm,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: ICON_COLORS,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Iniciar Sesión',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}