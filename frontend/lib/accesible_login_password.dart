import 'package:flutter/material.dart';
import 'package:frontend/students/daily_student_schedule.dart';
import 'admin/admin_menu.dart';
import 'professional/proffesional_menu.dart';
import 'api/arasaac_service.dart';
import 'api/auth_service.dart';
import 'components/app_colors.dart';
import 'components/error_window.dart';
import 'components/user_accesibility_info.dart';

class PasswordSlotEntry {
  final String keyword;
  final ArasaacPictogram pictogram;

  PasswordSlotEntry({
    required this.keyword,
    required this.pictogram,
  });
}

class AccessibleLoginPasswordPage extends StatefulWidget {
  final dynamic selectedUser;

  const AccessibleLoginPasswordPage({
    super.key,
    this.selectedUser,
  });

  @override
  State<AccessibleLoginPasswordPage> createState() =>
      _AccessibleLoginPasswordPageState();
}

class _AccessibleLoginPasswordPageState
    extends State<AccessibleLoginPasswordPage> {
  final ArasaacService _arasaacService = ArasaacService();
  final AuthService _authService = AuthService();

  // Pictogramas de cabecera y acción
  ArasaacPictogram? _pictoEntrar;
  ArasaacPictogram? _pictoLlave;
  ArasaacPictogram? _pictoMeter;
  ArasaacPictogram? _pictoContrasena;
  ArasaacPictogram? _pictoAcabar;

  // Los 11 pictogramas del teclado del wireframe
  final List<String> _keywordsTeclado = [
    'tortuga',
    'pollito',
    'caracol',
    'cactus',
    'hoja',
    'girasol',
    'barco',
    'avión',
    'coche',
    'campana',
    'guitarra',
  ];

  final List<ArasaacPictogram?> _tecladoPictogramas = List.filled(11, null);
  bool _isLoading = true;
  bool _isSubmitting = false;

  // Contraseña de 4 pictogramas seleccionada por el usuario (guarda palabra + pictograma)
  final List<PasswordSlotEntry?> _passwordSlots = List.filled(4, null);

  // Cadena concatenada de los pictogramas seleccionados (ej: "caracolhojatortugacactus")
  String get _passwordString =>
      _passwordSlots.map((slot) => slot?.keyword ?? '').join();

  @override
  void initState() {
    super.initState();
    _loadAllPictograms();
  }

  Future<void> _loadAllPictograms() async {
    try {
      // Cargamos los 5 pictogramas de interfaz + los 11 del teclado en paralelo
      final headerFutures = [
        _arasaacService.searchPictograms('entrar'),
        _arasaacService.searchPictograms('llave'),
        _arasaacService.searchPictograms('meter'),
        _arasaacService.searchPictograms('contraseña'),
        _arasaacService.searchPictograms('acabar'),
      ];

      final keyboardFutures = _keywordsTeclado
          .map((word) => _arasaacService.searchPictograms(word))
          .toList();

      final results = await Future.wait([...headerFutures, ...keyboardFutures]);

      if (!mounted) return;
      setState(() {
        if (results[0].isNotEmpty) _pictoEntrar = results[0].first;
        if (results[1].isNotEmpty) _pictoLlave = results[1].first;
        if (results[2].isNotEmpty) _pictoMeter = results[2].first;
        if (results[3].isNotEmpty) _pictoContrasena = results[3].first;
        if (results[4].isNotEmpty) _pictoAcabar = results[4].first;

        for (int i = 0; i < _keywordsTeclado.length; i++) {
          final list = results[5 + i];
          if (list.isNotEmpty) {
            _tecladoPictogramas[i] = list.first;
          }
        }
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Añade el pictograma y su string clave al primer hueco libre de los 4 cuadrados
  void _onPictogramPressed(int index) {
    final picto = _tecladoPictogramas[index];
    if (picto == null) return;

    final int nextEmptyIndex = _passwordSlots.indexWhere((slot) => slot == null);
    if (nextEmptyIndex != -1) {
      setState(() {
        _passwordSlots[nextEmptyIndex] = PasswordSlotEntry(
          keyword: _keywordsTeclado[index],
          pictogram: picto,
        );
      });
    }
  }

  // Borra el último pictograma introducido o vuelve atrás si ya estaba vacío
  void _clearLastOrBack() {
    final int lastFilledIndex =
    _passwordSlots.lastIndexWhere((slot) => slot != null);
    if (lastFilledIndex != -1) {
      setState(() {
        _passwordSlots[lastFilledIndex] = null;
      });
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _abrirErrorWindow({
    required String message,
    required int pictogramId,
  }) async {
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ErrorWindow(
          errorMessage: message,
          pictogramId: pictogramId,
        ),
      ),
    );
  }

  // Valida que los 4 pictogramas estén puestos, construye el string y entra al menú
  Future<void> _submitAccessiblePassword() async {
    if (_isSubmitting) return;

    final bool isComplete = _passwordSlots.every((slot) => slot != null);
    if (!isComplete) {
      await _abrirErrorWindow(
        message: 'Selecciona los 4 pictogramas de tu contraseña',
        pictogramId: 38264,
      );
      return;
    }

    final String passwordGenerada = _passwordString;
    final String loginUsername = (widget.selectedUser?['username'] ??
        widget.selectedUser?['name'] ??
        widget.selectedUser?['user'] ??
        '')
        .toString()
        .trim();
    final String displayName = (widget.selectedUser?['name'] ??
        widget.selectedUser?['username'] ??
        'Alumno')
        .toString();

    if (loginUsername.isEmpty) {
      await _abrirErrorWindow(
        message: 'No se pudo identificar al alumno seleccionado',
        pictogramId: 38264,
      );
      return;
    }

    setState(() => _isSubmitting = true);
    debugPrint(
        '[ACCESIBLE LOGIN] usuario=$loginUsername | pass=$passwordGenerada');

    final bool loginOk =
    await _authService.login(loginUsername, passwordGenerada);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!loginOk) {
      setState(() {
        for (int i = 0; i < _passwordSlots.length; i++) {
          _passwordSlots[i] = null;
        }
      });
      await _abrirErrorWindow(
        message: 'Contraseña incorrecta. Inténtalo de nuevo.',
        pictogramId: 38264,
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('¡Bienvenido/a, $displayName!'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 1),
      ),
    );

    final String? role = widget.selectedUser?['role']?.toString();
    final Widget menu;
    if (role == 'professional' || role == 'family-tutor') {
      menu = const ProfessionalMenu();
    } else if (role == 'admin') {
      menu = const AdminMenu();
    } else {
      await UserAccessibilityInfo().loadFromApi();
      menu = const StudentSchedulePage();
    }

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => menu),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.primaryLilac,
        foregroundColor: Colors.black,
        automaticallyImplyLeading: false,
        elevation: 0,
        leadingWidth: 90,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12.0, top: 6.0, bottom: 6.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) =>
            const Icon(Icons.school, color: Colors.white),
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_pictoEntrar != null)
              Image.network(
                _pictoEntrar!.imageUrl,
                width: 34,
                height: 34,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                    Icons.door_front_door_outlined,
                    size: 30,
                    color: Colors.black),
              )
            else
              const Icon(Icons.door_front_door_outlined,
                  size: 30, color: Colors.black),
            const SizedBox(width: 4),
            if (_pictoLlave != null)
              Image.network(
                _pictoLlave!.imageUrl,
                width: 26,
                height: 26,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                const Icon(Icons.vpn_key, size: 24, color: Colors.amber),
              )
            else
              const Icon(Icons.vpn_key, size: 24, color: Colors.amber),
            const SizedBox(width: 10),
            const Text(
              'Iniciar sesión',
              style: TextStyle(
                color: Colors.black,
                fontSize: 20,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 14.0),
          child: Column(
            children: [
              // FILA SUPERIOR: Botón circular volver/borrar a la izq + Pictogramas "Meter contraseña"
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _clearLastOrBack,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black, width: 3.0),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 34,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
                  const Expanded(
                    child: SizedBox(),
                  ),
                  Column(
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_pictoMeter != null)
                            Image.network(
                              _pictoMeter!.imageUrl,
                              width: 46,
                              height: 46,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                  Icons.move_to_inbox,
                                  size: 40,
                                  color: Colors.black87),
                            )
                          else
                            const Icon(Icons.move_to_inbox,
                                size: 40, color: Colors.black87),
                          const SizedBox(width: 8),
                          if (_pictoContrasena != null)
                            Image.network(
                              _pictoContrasena!.imageUrl,
                              width: 46,
                              height: 46,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                  Icons.lock_outline,
                                  size: 40,
                                  color: Colors.amber),
                            )
                          else
                            const Icon(Icons.lock_outline,
                                size: 40, color: Colors.amber),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Meter contraseña',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  const Expanded(
                    child: SizedBox(),
                  ),
                  const SizedBox(width: 52),
                ],
              ),

              const SizedBox(height: 18),

              // 4 CUADRADOS GRISES DE LA CONTRASEÑA SELECCIONADA
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 330),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(4, (index) {
                    final slot = _passwordSlots[index];
                    return GestureDetector(
                      onTap: slot != null
                          ? () {
                        setState(() {
                          _passwordSlots[index] = null;
                        });
                      }
                          : null,
                      child: Container(
                        width: 68,
                        height: 62,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.grey[400],
                          borderRadius: BorderRadius.circular(14),
                          border: slot != null
                              ? Border.all(
                              color: AppColors.primaryLilac, width: 2.0)
                              : null,
                        ),
                        child: slot != null
                            ? Image.network(
                          slot.pictogram.imageUrl,
                          fit: BoxFit.contain,
                        )
                            : const SizedBox.shrink(),
                      ),
                    );
                  }),
                ),
              ),

              const SizedBox(height: 20),

              // CUADRÍCULA DE 3x4: 11 PICTOGRAMAS DE ARASAAC + BOTÓN "ACABAR"
              Expanded(
                child: _isLoading
                    ? Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primaryLilac))
                    : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 340),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: 12,
                      gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 18,
                        mainAxisSpacing: 14,
                        childAspectRatio: 1.0,
                      ),
                      itemBuilder: (context, index) {
                        // Casilla 12 (índice 11): Botón blanco redondeado "Acabar"
                        if (index == 11) {
                          return GestureDetector(
                            onTap: _isSubmitting
                                ? null
                                : _submitAccessiblePassword,
                            child: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: _isSubmitting
                                  ? Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.primaryLilac,
                                ),
                              )
                                  : Column(
                                mainAxisAlignment:
                                MainAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: _pictoAcabar != null
                                        ? Image.network(
                                      _pictoAcabar!.imageUrl,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, __,
                                          ___) =>
                                      const Icon(
                                          Icons
                                              .check_circle_outline,
                                          size: 36,
                                          color: Colors
                                              .black),
                                    )
                                        : const Icon(
                                        Icons
                                            .check_circle_outline,
                                        size: 36,
                                        color: Colors.black),
                                  ),
                                  const Text(
                                    'Acabar',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        // Casillas 0..10: Los 11 pictogramas de ARASAAC
                        final picto = _tecladoPictogramas[index];
                        return GestureDetector(
                          onTap: () => _onPictogramPressed(index),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            color: Colors.transparent,
                            child: picto != null
                                ? Image.network(
                              picto.imageUrl,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                              const Icon(Icons.image_outlined,
                                  size: 40,
                                  color: Colors.black54),
                            )
                                : const Center(
                              child: Icon(Icons.image_outlined,
                                  size: 36, color: Colors.black38),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),

      // PIE DE PÁGINA COPYRIGHT
    );
  }
}