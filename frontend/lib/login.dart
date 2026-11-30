import 'package:flutter/material.dart';
import 'package:frontend/students/daily_student_schedule.dart';
import 'package:frontend/tutor/view_tutored.dart';
import 'accesible_login.dart';
import 'admin/admin_menu.dart';
import 'professional/proffesional_menu.dart';
import 'api/auth_service.dart';
import 'tutor/tutor_menu.dart';
import 'components/app_colors.dart';
import 'components/user_accesibility_info.dart';

const int PASSWORD_MAX_LENGTH = 8;

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();

  // Los controladores son para los inputs
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isPasswordVisible = false;

  // Conexión con la API
  final AuthService _authService = AuthService();

  // Libera memoria destruyendo los controladores
  @override
  void dispose() {
    _userController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Envía el formulario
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
        // Consultamos el perfil autenticado para conocer el tipo de usuario
        final String? role = await _authService.obtenerRolUsuario();
        if (!mounted) return;

        final Widget menu;
        if (role == 'student') {
          await UserAccessibilityInfo().loadFromApi();
          menu = const StudentSchedulePage();
        } else if (role == 'professional') {
          menu = const ProfessionalMenu();
        } else if (role == 'family-tutor') {
          menu = const ViewTutoredPage();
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
        backgroundColor: AppColors.primaryLilac,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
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
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ICONO
                          const Icon(
                            Icons.lock_outline_rounded,
                            size: 64,
                            color: AppColors.primaryLilac,
                          ),
                          const SizedBox(height: 16),

                          // TITULO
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

                          // CAMPO USUARIO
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
                                return 'El usuario está vacío';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),

                          // CAMPO CONTRASEÑA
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
                                return 'La contraseña está vacía';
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
                                    color: AppColors.primaryLilac,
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
                              backgroundColor: AppColors.primaryLilac,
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