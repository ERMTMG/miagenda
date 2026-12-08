import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'api/auth_service.dart';
import 'api/arasaac_service.dart';
import 'login.dart';
import 'accesible_login_password.dart';
import 'components/app_colors.dart';

class AccessibleLoginPage extends StatefulWidget {
  final Map<String, dynamic>? selectedClass;

  const AccessibleLoginPage({
    super.key,
    this.selectedClass,
  });

  @override
  State<AccessibleLoginPage> createState() => _AccessibleLoginPageState();
}

class _AccessibleLoginPageState extends State<AccessibleLoginPage> {
  final ArasaacService _arasaacService = ArasaacService();
  final AuthService _authService = AuthService();
  final TextEditingController _searchController = TextEditingController();

  ArasaacPictogram? _pictoEntrar;
  ArasaacPictogram? _pictoLlave;
  ArasaacPictogram? _pictoElegir;
  ArasaacPictogram? _pictoUsuarios;

  List<dynamic> _users = [];
  String _searchQuery = '';
  bool _isLoading = true;
  int? _selectedUserIndex;

  int _currentPage = 1;
  static const int _itemsPerPage = 9;

  int? get _classId {
    final raw = widget.selectedClass?['id'] ?? widget.selectedClass?['classId'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString() ?? '');
  }

  String? get _className {
    final raw = widget.selectedClass?['className'] ??
        widget.selectedClass?['name'];
    if (raw != null && raw.toString().trim().isNotEmpty) {
      return raw.toString().trim();
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _initPageData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initPageData() async {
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
    } catch (_) {}
  }

  Future<void> _loadAccessibleUsers() async {
    setState(() {
      _isLoading = true;
      _selectedUserIndex = null;
    });

    final int? targetClassId = _classId;
    bool ok = false;

    if (targetClassId != null) {
      ok = await _authService.obtenerUsuariosPublicosDeClase(targetClassId);
    }

    if (!mounted) return;
    setState(() {
      _users = ok ? List.from(_authService.usuariosPublicos) : [];
      _currentPage = 1;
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
      } catch (_) {
        return null;
      }
    } else if (rawImage is Map && rawImage['data'] is List) {
      bytes = Uint8List.fromList(List.from(rawImage['data']).cast<int>());
    }

    if (bytes == null || bytes.isEmpty) return null;

    final bool isPng = bytes.length >= 4 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47;
    final bool isJpg =
        bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xD8;
    final bool isGif = bytes.length >= 3 &&
        bytes[0] == 0x47 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46;
    final bool isWebp = bytes.length >= 4 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46;

    if (!isPng && !isJpg && !isGif && !isWebp) {
      try {
        final String asText = utf8.decode(bytes).trim();
        final String clean2 =
        (asText.contains(',') ? asText.split(',').last : asText)
            .replaceAll(RegExp(r'\s+'), '');
        return base64Decode(base64.normalize(clean2));
      } catch (_) {}
    }

    return bytes;
  }

  String _resolveUserDisplayName(dynamic user) {
    if (user is! Map) return '';
    return (user['name'] ?? user['username'] ?? user['user'] ?? '')
        .toString()
        .trim();
  }

  List<dynamic> get _filteredUsers {
    if (_searchQuery.trim().isEmpty) return _users;
    final query = _searchQuery.trim().toLowerCase();
    return _users.where((u) {
      final name = _resolveUserDisplayName(u).toLowerCase();
      return name.contains(query);
    }).toList();
  }

  int get _totalPages {
    final total = _filteredUsers.length;
    if (total == 0) return 1;
    return (total / _itemsPerPage).ceil();
  }

  List<dynamic> get _pagedUsers {
    final filtered = _filteredUsers;
    if (filtered.isEmpty) return [];
    final int safePage = _currentPage.clamp(1, _totalPages);
    final int startIndex = (safePage - 1) * _itemsPerPage;
    final int endIndex = (startIndex + _itemsPerPage).clamp(0, filtered.length);
    return filtered.sublist(startIndex, endIndex);
  }

  void _confirmSelection() {
    final visibleUsers = _pagedUsers;
    if (_selectedUserIndex == null ||
        _selectedUserIndex! >= visibleUsers.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecciona un alumno primero'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final dynamic selectedUser = visibleUsers[_selectedUserIndex!];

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
    final int safeCurrentPage = _currentPage.clamp(1, _totalPages);
    final bool canGoPrev = safeCurrentPage > 1 && !_isLoading;
    final bool canGoNext = safeCurrentPage < _totalPages && !_isLoading;
    final List<dynamic> visibleUsers = _pagedUsers;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primaryLilac,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        elevation: 0,
        leadingWidth: 78,
        leading: Padding(
          padding: const EdgeInsets.only(left: 10.0, top: 4.0, bottom: 4.0),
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
                width: 38,
                height: 38,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.door_front_door_outlined,
                  size: 32,
                  color: Colors.black,
                ),
              )
            else
              const Icon(
                Icons.door_front_door_outlined,
                size: 32,
                color: Colors.black,
              ),
            const SizedBox(width: 2),
            if (_pictoLlave != null)
              Image.network(
                _pictoLlave!.imageUrl,
                width: 28,
                height: 28,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                const Icon(Icons.vpn_key, size: 24, color: Colors.amber),
              )
            else
              const Icon(Icons.vpn_key, size: 24, color: Colors.amber),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'Iniciar sesión',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 12.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 4),

              // 1. CÁPSULA SUPERIOR CON PICTOGRAMAS + TEXTO "Seleccionar usuario"
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7E2E0),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_pictoElegir != null)
                      Image.network(
                        _pictoElegir!.imageUrl,
                        width: 54,
                        height: 54,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.touch_app_outlined,
                          size: 44,
                          color: Colors.black87,
                        ),
                      )
                    else
                      const Icon(
                        Icons.touch_app_outlined,
                        size: 44,
                        color: Colors.black87,
                      ),
                    const SizedBox(width: 12),
                    if (_pictoUsuarios != null)
                      Image.network(
                        _pictoUsuarios!.imageUrl,
                        width: 54,
                        height: 54,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.groups_outlined,
                          size: 44,
                          color: Colors.black87,
                        ),
                      )
                    else
                      const Icon(
                        Icons.groups_outlined,
                        size: 44,
                        color: Colors.black87,
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 6),

              Text(
                _className != null
                    ? 'Seleccionar usuario · $_className'
                    : 'Seleccionar usuario',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w400,
                  color: Colors.black87,
                ),
              ),

              const SizedBox(height: 14),

              // 2. BARRA DE BÚSQUEDA LILA SUAVE CON LUPA
              Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFCCB8C3),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search,
                      size: 26,
                      color: Colors.black,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) {
                          setState(() {
                            _searchQuery = value;
                            _currentPage = 1;
                            _selectedUserIndex = null;
                          });
                        },
                        style: const TextStyle(
                          fontSize: 15,
                          color: Colors.black87,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          hintText: '',
                        ),
                      ),
                    ),
                    if (_searchQuery.isNotEmpty)
                      InkWell(
                        onTap: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                            _currentPage = 1;
                            _selectedUserIndex = null;
                          });
                        },
                        child: const Icon(
                          Icons.close,
                          size: 18,
                          color: Colors.black54,
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // 3. CUADRÍCULA DE 3x3
              if (_isLoading)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 80.0),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryLilac,
                    ),
                  ),
                )
              else if (visibleUsers.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 64.0),
                  child: Text(
                    _authService.lastError ??
                        'No hay alumnos en esta clase',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors.black54,
                    ),
                  ),
                )
              else
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 245),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _itemsPerPage,
                      gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: 1.0,
                      ),
                      itemBuilder: (context, index) {
                        final bool hasUserData = index < visibleUsers.length;
                        final bool isSelected =
                            hasUserData && _selectedUserIndex == index;

                        final dynamic user =
                        hasUserData ? visibleUsers[index] : null;
                        final Uint8List? imageBytes =
                        hasUserData ? _decodeUserImage(user) : null;
                        final String userName =
                        hasUserData ? _resolveUserDisplayName(user) : '';

                        return GestureDetector(
                          onTap: hasUserData
                              ? () {
                            setState(() {
                              _selectedUserIndex = index;
                            });
                          }
                              : null,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            decoration: BoxDecoration(
                              color: const Color(0xFFBCBCBC),
                              borderRadius: BorderRadius.circular(12),
                              border: isSelected
                                  ? Border.all(
                                color: const Color(0xFF39C12C),
                                width: 2.5,
                              )
                                  : Border.all(
                                color: Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                            child: hasUserData
                                ? Padding(
                              padding: const EdgeInsets.all(4.0),
                              child: Column(
                                mainAxisAlignment:
                                MainAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: imageBytes != null
                                        ? ClipRRect(
                                      borderRadius:
                                      BorderRadius.circular(8),
                                      child: Image.memory(
                                        imageBytes,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                        : const Icon(
                                      Icons.person,
                                      size: 26,
                                      color: Colors.black87,
                                    ),
                                  ),
                                  if (userName.isNotEmpty) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      userName,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w500,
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

              const SizedBox(height: 20),

              // 4. BARRA DE PAGINACIÓN: [ (<<)   1 de 2   (>>) ]
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14.0),
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCCB8C3),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: canGoPrev
                            ? () => setState(() {
                          _currentPage = safeCurrentPage - 1;
                          _selectedUserIndex = null;
                        })
                            : null,
                        child: Container(
                          width: 44,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.keyboard_double_arrow_left,
                            size: 20,
                            color: canGoPrev ? Colors.black87 : Colors.black38,
                          ),
                        ),
                      ),
                      Text(
                        '$safeCurrentPage de $_totalPages',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
                        ),
                      ),
                      InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: canGoNext
                            ? () => setState(() {
                          _currentPage = safeCurrentPage + 1;
                          _selectedUserIndex = null;
                        })
                            : null,
                        child: Container(
                          width: 44,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.keyboard_double_arrow_right,
                            size: 20,
                            color: canGoNext ? Colors.black87 : Colors.black38,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // 5. FILA INFERIOR: Volver / Login por texto + Flecha grande confirmar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (Navigator.canPop(context)) ...[
                        InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.black,
                                width: 2.8,
                              ),
                            ),
                            child: const Center(
                              child: Icon(
                                Icons.arrow_back_rounded,
                                size: 30,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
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
                            horizontal: 18,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(25),
                          ),
                          elevation: 0,
                        ),
                        child: const Text(
                          'Inicio de sesión\npor texto',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.15,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ),
                    ],
                  ),

                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _confirmSelection,
                    child: Container(
                      width: 66,
                      height: 66,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.transparent,
                        border: Border.all(color: Colors.black, width: 3.5),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.arrow_forward_rounded,
                          size: 44,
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

      // 6. PIE DE PÁGINA COPYRIGHT
      bottomNavigationBar: Container(
        color: const Color(0xFFD9D9D9),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        child: const Row(
          children: [
            Icon(Icons.copyright, size: 14, color: Colors.black87),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Copyright Seluvis, 2026',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.black87, fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }
}