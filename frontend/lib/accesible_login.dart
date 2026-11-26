import 'dart:convert';
import 'package:flutter/material.dart';
import 'api/admin_service.dart';
import 'api/arasaac_service.dart';
import 'login.dart';
import 'accesible_login_password.dart';
import 'components/app_colors.dart';

class AccessibleLoginPage extends StatefulWidget {
  const AccessibleLoginPage({super.key});

  @override
  State<AccessibleLoginPage> createState() => _AccessibleLoginPageState();
}

class _AccessibleLoginPageState extends State<AccessibleLoginPage> {
  final ArasaacService _arasaacService = ArasaacService();

  // Pictogramas obtenidos desde tu API de ARASAAC
  ArasaacPictogram? _pictoEntrar;
  ArasaacPictogram? _pictoLlave;
  ArasaacPictogram? _pictoElegir;
  ArasaacPictogram? _pictoUsuarios;

  List<dynamic> _users = [];
  bool _isLoading = true;
  int? _selectedUserIndex;

  // Paginación de 4 columnas x 5 filas = 20 usuarios por página
  int _currentPage = 0;
  static const int _itemsPerPage = 20;

  @override
  void initState() {
    super.initState();
    _initPageData();
  }

  Future<void> _initPageData() async {
    // Cargamos en paralelo los 4 pictogramas desde tu ArasaacService y los usuarios
    await Future.wait([
      _loadArasaacHeaderPictograms(),
      _loadAccessibleUsers(),
    ]);
  }

  Future<void> _loadArasaacHeaderPictograms() async {
    try {
      final results = await Future.wait([
        _arasaacService.searchPictograms('entrar'),
        _arasaacService.searchPictograms('llave'),
        _arasaacService.searchPictograms('elegir'),
        _arasaacService.searchPictograms('usuarios'),
      ]);

      if (!mounted) return;
      setState(() {
        if (results[0].isNotEmpty) _pictoEntrar = results[0].first;
        if (results[1].isNotEmpty) _pictoLlave = results[1].first;
        if (results[2].isNotEmpty) _pictoElegir = results[2].first;
        if (results[3].isNotEmpty) _pictoUsuarios = results[3].first;
      });
    } catch (_) {
      // Si falla la red, los fallbacks visuales de los widgets cubren los iconos
    }
  }

  Future<void> _loadAccessibleUsers() async {
    try {
      final usuariosApi = await AdminService().obtenerUsuarios();
      if (!mounted) return;
      setState(() {
        _users = usuariosApi
            .where((u) => u['usable'] == null || u['usable'] == true || u['usable'] == 1)
            .toList();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _users = [];
        _isLoading = false;
      });
    }
  }

  void _goToPage(int newPage) {
    setState(() {
      _currentPage = newPage;
      _selectedUserIndex = null;
    });
  }

  void _confirmSelection() {
    if (_selectedUserIndex == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecciona un usuario primero'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final dynamic selectedUser =
    (_users.isNotEmpty && _selectedUserIndex! < _users.length)
        ? _users[_selectedUserIndex!]
        : null;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AccessibleLoginPasswordPage(
          selectedUser: selectedUser,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int totalPages = _users.isEmpty ? 1 : (_users.length / _itemsPerPage).ceil();
    final int safeCurrentPage = _currentPage.clamp(0, totalPages - 1);
    final int startIndex = safeCurrentPage * _itemsPerPage;
    final Color pillLilacColor = AppColors.primaryLilac.withOpacity(0.35);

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
            errorBuilder: (_, __, ___) => const Icon(Icons.school, color: Colors.white),
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Pictograma "entrar" de ArasaacService
            if (_pictoEntrar != null)
              Image.network(
                _pictoEntrar!.imageUrl,
                width: 34,
                height: 34,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                const Icon(Icons.door_front_door_outlined, size: 30, color: Colors.black),
              )
            else
              const Icon(Icons.door_front_door_outlined, size: 30, color: Colors.black),

            const SizedBox(width: 4),

            // Pictograma "llave" de ArasaacService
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
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
          child: Column(
            children: [
              const SizedBox(height: 6),

              // CABECERA CON FLECHAS << Y >> + PICTOGRAMAS DE SELECCIONAR USUARIO
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Botón << página anterior
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: safeCurrentPage > 0
                        ? () => _goToPage(safeCurrentPage - 1)
                        : null,
                    child: Container(
                      width: 50,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.grey[400],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        Icons.keyboard_double_arrow_left,
                        color: safeCurrentPage > 0 ? Colors.black87 : Colors.black38,
                        size: 22,
                      ),
                    ),
                  ),

                  // Pictogramas centrales ("elegir" y "usuarios") + Texto "Seleccionar usuario"
                  Column(
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_pictoElegir != null)
                            Image.network(
                              _pictoElegir!.imageUrl,
                              width: 50,
                              height: 50,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                              const Icon(Icons.touch_app_outlined, size: 42, color: Colors.black87),
                            )
                          else
                            const Icon(Icons.touch_app_outlined, size: 42, color: Colors.black87),

                          const SizedBox(width: 10),

                          if (_pictoUsuarios != null)
                            Image.network(
                              _pictoUsuarios!.imageUrl,
                              width: 50,
                              height: 50,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                              const Icon(Icons.groups_outlined, size: 42, color: Colors.black87),
                            )
                          else
                            const Icon(Icons.groups_outlined, size: 42, color: Colors.black87),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Seleccionar usuario',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),

                  // Botón >> página siguiente
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: safeCurrentPage < totalPages - 1
                        ? () => _goToPage(safeCurrentPage + 1)
                        : null,
                    child: Container(
                      width: 50,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Colors.grey[400],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        Icons.keyboard_double_arrow_right,
                        color: safeCurrentPage < totalPages - 1 ? Colors.black87 : Colors.black38,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // CUADRÍCULA DE USUARIOS 4x5 CON CUADRADOS MÁS PEQUEÑOS Y CENTRADOS
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.primaryLilac))
                    : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 310),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _itemsPerPage,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 14,
                        childAspectRatio: 1.15,
                      ),
                      itemBuilder: (context, index) {
                        final int globalIndex = startIndex + index;
                        final bool hasUserData = globalIndex < _users.length;
                        final bool isSelected = _selectedUserIndex == globalIndex;

                        final dynamic user = hasUserData ? _users[globalIndex] : null;
                        final String? imageBinary = user?['imageBinary']?.toString();
                        final String? userName = user?['name']?.toString();

                        return GestureDetector(
                          onTap: hasUserData
                              ? () {
                            setState(() {
                              _selectedUserIndex = globalIndex;
                            });
                          }
                              : null,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            decoration: BoxDecoration(
                              color: Colors.grey[400],
                              borderRadius: BorderRadius.circular(12),
                              border: isSelected
                                  ? Border.all(color: Colors.green, width: 2.5)
                                  : Border.all(color: Colors.transparent, width: 2.5),
                            ),
                            child: hasUserData
                                ? Padding(
                              padding: const EdgeInsets.all(3.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: (imageBinary != null && imageBinary.isNotEmpty)
                                        ? ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.memory(
                                        base64Decode(imageBinary),
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                        : const Icon(
                                      Icons.person,
                                      size: 24,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  if (userName != null && userName.isNotEmpty) ...[
                                    const SizedBox(height: 1),
                                    Text(
                                      userName,
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ],
                              ),
                            )
                                : const SizedBox.shrink(),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // CONTROLES DE PAGINACIÓN EN PÍLDORAS LILA SUAVE
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Flecha izquierda
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: (safeCurrentPage > 0 && !_isLoading)
                        ? () => _goToPage(safeCurrentPage - 1)
                        : null,
                    child: Container(
                      width: 60,
                      height: 38,
                      decoration: BoxDecoration(
                        color: pillLilacColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Transform.flip(
                        flipX: true,
                        child: Icon(
                          Icons.play_arrow_outlined,
                          color: (safeCurrentPage > 0 && !_isLoading)
                              ? Colors.black87
                              : Colors.black26,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Texto central de páginas
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
                    decoration: BoxDecoration(
                      color: pillLilacColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Página ${safeCurrentPage + 1}-$totalPages (${_users.length} usuarios)',
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Flecha derecha
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: (safeCurrentPage < totalPages - 1 && !_isLoading)
                        ? () => _goToPage(safeCurrentPage + 1)
                        : null,
                    child: Container(
                      width: 60,
                      height: 38,
                      decoration: BoxDecoration(
                        color: pillLilacColor,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        Icons.play_arrow_outlined,
                        color: (safeCurrentPage < totalPages - 1 && !_isLoading)
                            ? Colors.black87
                            : Colors.black26,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // FILA INFERIOR: Botón "Ir a login normal" a la izquierda + Flecha grande confirmar a la derecha
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const LoginPage(),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryLilac,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Ir a login normal',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
                    ),
                  ),

                  // Círculo grande con borde negro y flecha gruesa hacia la derecha
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _confirmSelection,
                    child: Container(
                      width: 74,
                      height: 74,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.transparent,
                        border: Border.all(color: Colors.black, width: 4.0),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 48,
                          color: Colors.black,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}