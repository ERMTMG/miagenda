import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'api/auth_service.dart';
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
  final AuthService _authService = AuthService();

  // Pictogramas obtenidos desde tu API de ARASAAC
  ArasaacPictogram? _pictoEntrar;
  ArasaacPictogram? _pictoLlave;
  ArasaacPictogram? _pictoElegir;
  ArasaacPictogram? _pictoUsuarios;

  List<dynamic> _users = [];
  bool _isLoading = true;
  int? _selectedUserIndex;

  // Paginación de servidor: 4 columnas x 5 filas = 20 estudiantes por página (empieza en 1)
  int _currentPage = 1;
  int _totalPages = 1;
  static const int _itemsPerPage = 20;

  @override
  void initState() {
    super.initState();
    _initPageData();
  }

  Future<void> _initPageData() async {
    await Future.wait([
      _loadArasaacHeaderPictograms(),
      _loadAccessibleUsers(page: 1),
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
    } catch (_) {}
  }

  Future<void> _loadAccessibleUsers({int page = 1}) async {
    setState(() {
      _isLoading = true;
      _selectedUserIndex = null;
    });

    final bool ok = await _authService.obtenerUsuariosPublicos(
      page: page,
      pageSize: _itemsPerPage,
    );

    if (!mounted) return;
    setState(() {
      if (ok) {
        _users = List<dynamic>.from(_authService.usuariosPublicos);
        _currentPage = _authService.paginaActualPublica;
        _totalPages = _authService.totalPaginasPublicas;
      } else {
        _users = [];
      }
      _isLoading = false;
    });
  }

  Uint8List? _decodeUserImage(dynamic user) {
    if (user is! Map) return null;
    final dynamic rawImage = user['imgBlob'] ??
        user['imageBinary'] ??
        user['image'] ??
        user['pfp'] ??
        user['avatar'];

    if (rawImage == null || (rawImage is String && rawImage.isEmpty)) {
      debugPrint('[IMG DEBUG] ${user['name']}: sin imagen (null o vacía). Claves=${user.keys.toList()}');
      return null;
    }

    Uint8List? bytes;
    if (rawImage is String) {
      try {
        final String clean = (rawImage.contains(',')
            ? rawImage.split(',').last
            : rawImage)
            .replaceAll(RegExp(r'\s+'), '');
        bytes = base64Decode(base64.normalize(clean));
      } catch (e) {
        debugPrint('[IMG DEBUG] ${user['name']}: error base64Decode -> $e');
        return null;
      }
    } else if (rawImage is Map && rawImage['data'] is List) {
      bytes = Uint8List.fromList(List<int>.from(rawImage['data']));
    }

    if (bytes == null || bytes.isEmpty) return null;

    // Comprobamos cabecera real de imagen (PNG, JPG, GIF o WEBP)
    final bool isPng = bytes.length >= 4 &&
        bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E && bytes[3] == 0x47;
    final bool isJpg = bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xD8;
    final bool isGif = bytes.length >= 3 &&
        bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46;
    final bool isWebp = bytes.length >= 4 &&
        bytes[0] == 0x52 && bytes[1] == 0x49 && bytes[2] == 0x46 && bytes[3] == 0x46;

    // Si en el backend se guardó con Buffer.from(str) sin 'base64', llega doblemente codificado
    if (!isPng && !isJpg && !isGif && !isWebp) {
      try {
        final String asText = utf8.decode(bytes).trim();
        final String clean2 = (asText.contains(',')
            ? asText.split(',').last
            : asText)
            .replaceAll(RegExp(r'\s+'), '');
        final decoded2 = base64Decode(base64.normalize(clean2));
        debugPrint('[IMG DEBUG] ${user['name']}: doble Base64 corregido (${decoded2.length} bytes)');
        return decoded2;
      } catch (_) {
        debugPrint('[IMG DEBUG] ${user['name']}: formato no reconocido, primeros bytes=${bytes.take(12).toList()}');
      }
    }

    return bytes;
  }

  String _resolveUserDisplayName(dynamic user) {
    if (user is! Map) return '';
    return (user['name'] ?? user['username'] ?? user['user'] ?? '')
        .toString()
        .trim();
  }

  void _confirmSelection() {
    if (_selectedUserIndex == null || _selectedUserIndex! >= _users.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecciona un alumno primero'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final dynamic selectedUser = _users[_selectedUserIndex!];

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
    final bool canGoPrev = _currentPage > 1 && !_isLoading;
    final bool canGoNext = _currentPage < _totalPages && !_isLoading;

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
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
          child: Column(
            children: [
              const SizedBox(height: 6),

              // CABECERA CON FLECHAS << Y >> + PICTOGRAMAS DE SELECCIONAR USUARIO
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: canGoPrev
                        ? () => _loadAccessibleUsers(page: _currentPage - 1)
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
                        color: canGoPrev ? Colors.black87 : Colors.black38,
                        size: 22,
                      ),
                    ),
                  ),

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
                              errorBuilder: (_, __, ___) => const Icon(
                                  Icons.touch_app_outlined,
                                  size: 42,
                                  color: Colors.black87),
                            )
                          else
                            const Icon(Icons.touch_app_outlined,
                                size: 42, color: Colors.black87),
                          const SizedBox(width: 10),
                          if (_pictoUsuarios != null)
                            Image.network(
                              _pictoUsuarios!.imageUrl,
                              width: 50,
                              height: 50,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                  Icons.groups_outlined,
                                  size: 42,
                                  color: Colors.black87),
                            )
                          else
                            const Icon(Icons.groups_outlined,
                                size: 42, color: Colors.black87),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _totalPages > 1
                            ? 'Seleccionar usuario ($_currentPage/$_totalPages)'
                            : 'Seleccionar usuario',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),

                  InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: canGoNext
                        ? () => _loadAccessibleUsers(page: _currentPage + 1)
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
                        color: canGoNext ? Colors.black87 : Colors.black38,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // CUADRÍCULA DE 4x5 (MÁXIMO 20 ESTUDIANTES POR PÁGINA)
              Expanded(
                child: _isLoading
                    ? const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.primaryLilac))
                    : _users.isEmpty
                    ? const Center(
                  child: Text(
                    'No hay alumnos dados de alta',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black54,
                    ),
                  ),
                )
                    : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 310),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _itemsPerPage,
                      gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 14,
                        childAspectRatio: 1.15,
                      ),
                      itemBuilder: (context, index) {
                        final bool hasUserData = index < _users.length;
                        final bool isSelected =
                            hasUserData && _selectedUserIndex == index;

                        final dynamic user =
                        hasUserData ? _users[index] : null;
                        final Uint8List? imageBytes =
                        hasUserData ? _decodeUserImage(user) : null;
                        final String userName = hasUserData
                            ? _resolveUserDisplayName(user)
                            : '';

                        return GestureDetector(
                          onTap: hasUserData
                              ? () {
                            setState(() {
                              _selectedUserIndex = index;
                            });
                          }
                              : null,
                          child: AnimatedContainer(
                            duration:
                            const Duration(milliseconds: 150),
                            decoration: BoxDecoration(
                              color: hasUserData
                                  ? Colors.grey[400]
                                  : Colors.grey[300],
                              borderRadius: BorderRadius.circular(12),
                              border: isSelected
                                  ? Border.all(
                                  color: Colors.green, width: 2.5)
                                  : Border.all(
                                  color: Colors.transparent,
                                  width: 2.5),
                            ),
                            child: hasUserData
                                ? Padding(
                              padding:
                              const EdgeInsets.all(3.0),
                              child: Column(
                                mainAxisAlignment:
                                MainAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: imageBytes != null
                                        ? ClipRRect(
                                      borderRadius:
                                      BorderRadius
                                          .circular(8),
                                      child: Image.memory(
                                        imageBytes,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                        : const Icon(
                                      Icons.person,
                                      size: 24,
                                      color:
                                      Colors.black87,
                                    ),
                                  ),
                                  if (userName.isNotEmpty) ...[
                                    const SizedBox(height: 1),
                                    Text(
                                      userName,
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight:
                                        FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                      maxLines: 1,
                                      overflow:
                                      TextOverflow.ellipsis,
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

              const SizedBox(height: 8),

              // FILA INFERIOR: Botón "Ir a login normal" + Flecha grande confirmar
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
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Ir a login normal',
                      style:
                      TextStyle(fontSize: 12, fontWeight: FontWeight.w400),
                    ),
                  ),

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