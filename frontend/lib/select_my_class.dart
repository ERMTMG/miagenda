import 'package:flutter/material.dart';
import 'api/auth_service.dart';
import 'components/custom_app_bar.dart';
import 'components/user_accesibility_info.dart';
import 'accesible_login.dart';
import 'login.dart';

class SelectMyClassPage extends StatefulWidget {
  final ValueChanged? onClassSelected;
  final VoidCallback? onBackTap;

  const SelectMyClassPage({
    super.key,
    this.onClassSelected,
    this.onBackTap,
  });

  @override
  State<SelectMyClassPage> createState() => _SelectMyClassPageState();
}

class _SelectMyClassPageState extends State<SelectMyClassPage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final AuthService _authService = AuthService();

  List _allClasses = [];
  bool _isLoading = true;
  int _currentPage = 1;
  static const int _itemsPerPage = 3;

  int get _totalPages {
    if (_allClasses.isEmpty) return 1;
    return (_allClasses.length / _itemsPerPage).ceil();
  }

  List get _visibleClasses {
    if (_allClasses.isEmpty) return [];
    final int startIndex = (_currentPage - 1) * _itemsPerPage;
    if (startIndex >= _allClasses.length) return [];
    final int endIndex =
    (startIndex + _itemsPerPage).clamp(0, _allClasses.length);
    return _allClasses.sublist(startIndex, endIndex);
  }

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  Future<void> _loadClasses() async {
    setState(() => _isLoading = true);

    final bool ok = await _authService.obtenerClasesPublicas(pageSize: 64);

    if (!mounted) return;
    setState(() {
      _allClasses = ok
          ? _authService.clasesPublicas
          .whereType()
          .map((c) => Map<String, dynamic>.from(c))
          .toList()
          : [];
      _currentPage = 1;
      _isLoading = false;
    });
  }

  void _selectClass(Map<String, dynamic> classItem) {
    final safeClass = Map<String, dynamic>.from(classItem);
    if (widget.onClassSelected != null) {
      widget.onClassSelected!(safeClass);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AccessibleLoginPage(
          selectedClass: safeClass,
        ),
      ),
    );
  }

  void _goBack() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleClasses = _visibleClasses;

    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color textCol = _accessibilityInfo.textColor;
        final Color softPill = _accessibilityInfo.softPillColor;
        final Color outerCardBg = _accessibilityInfo.isDarkMode
            ? _accessibilityInfo.cardColor
            : const Color(0xFFDADADA);
        final Color innerCardBg = _accessibilityInfo.isDarkMode
            ? const Color(0xFF38333B)
            : const Color(0xFFECECEC);
        final double btnScale =
        _accessibilityInfo.buttonScale.clamp(0.85, 1.25);
        final double fScale = _accessibilityInfo.fontScale;
        final Color buttonFgColor =
        _accessibilityInfo.isDarkMode ? Colors.black87 : Colors.white;
        final Color primaryColor = _accessibilityInfo.primaryColor;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Elegir mi clase',
            showProfileIcon: false,
          ),
          body: SafeArea(
            child: Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Spacer(flex: 1),

                  // 1. PREGUNTA PRINCIPAL CENTRADA
                  Text(
                    '¿Cuál es tu\nclase?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32 * fScale,
                      height: 1.2,
                      fontWeight: FontWeight.w400,
                      color: textCol,
                    ),
                  ),

                  const SizedBox(height: 36),

                  // 2. BLOQUE CENTRAL "Mis clases" + TARJETAS + PAGINACIÓN
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    decoration: BoxDecoration(
                      color: outerCardBg,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.school_outlined,
                              size: 32,
                              color: textCol,
                            ),
                            Expanded(
                              child: Text(
                                'Mis clases',
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 19 * fScale,
                                  fontWeight: FontWeight.w400,
                                  color: textCol,
                                ),
                              ),
                            ),
                            const SizedBox(width: 32),
                          ],
                        ),

                        const SizedBox(height: 12),

                        if (_isLoading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 36.0),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (visibleClasses.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 32.0),
                            child: Text(
                              _authService.lastError ??
                                  'No hay clases disponibles',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16 * fScale,
                                color: textCol,
                              ),
                            ),
                          )
                        else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: List.generate(_itemsPerPage, (index) {
                              if (index >= visibleClasses.length) {
                                return const Expanded(child: SizedBox.shrink());
                              }

                              final classItem = visibleClasses[index];
                              final String className =
                                  classItem['className']?.toString() ??
                                      classItem['name']?.toString() ??
                                      'Clase ${index + 1}';

                              final dynamic rawCount =
                                  classItem['studentsCount'] ??
                                      classItem['membersCount'] ??
                                      classItem['memberCount'];
                              final int? count = rawCount is num
                                  ? rawCount.toInt()
                                  : int.tryParse(rawCount?.toString() ?? '');

                              return Expanded(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    left: index == 0 ? 0 : 4,
                                    right: index == _itemsPerPage - 1 ? 0 : 4,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: innerCardBg,
                                      borderRadius: BorderRadius.circular(22),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          className,
                                          textAlign: TextAlign.center,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 17 * fScale,
                                            fontWeight: FontWeight.w400,
                                            color: textCol,
                                          ),
                                        ),
                                        if (count != null) ...[
                                          const SizedBox(height: 6),
                                          Text(
                                            '$count alumnos',
                                            textAlign: TextAlign.center,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13 * fScale,
                                              fontWeight: FontWeight.w400,
                                              color: textCol,
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 12),
                                        InkWell(
                                          borderRadius:
                                          BorderRadius.circular(16),
                                          onTap: () => _selectClass(classItem),
                                          child: Container(
                                            width: double.infinity,
                                            constraints: BoxConstraints(
                                              minHeight: 32 * btnScale,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: softPill,
                                              borderRadius:
                                              BorderRadius.circular(16),
                                            ),
                                            alignment: Alignment.center,
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                'Ver clase',
                                                style: TextStyle(
                                                  fontSize: 13 * fScale,
                                                  fontWeight: FontWeight.w400,
                                                  color: _accessibilityInfo
                                                      .isDarkMode
                                                      ? Colors.black87
                                                      : Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),

                        const SizedBox(height: 14),

                        // Barra de paginación: [ (<<)   1 de 1   (>>) ]
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14.0),
                          child: Container(
                            constraints: BoxConstraints(minHeight: 34 * btnScale),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: softPill,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: (_currentPage > 1 && !_isLoading)
                                      ? () => setState(() => _currentPage--)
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
                                      color: (_currentPage > 1 && !_isLoading)
                                          ? Colors.black87
                                          : Colors.black38,
                                    ),
                                  ),
                                ),
                                Flexible(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8.0),
                                    child: Text(
                                      '$_currentPage de $_totalPages',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 18 * fScale,
                                        fontWeight: FontWeight.w400,
                                        color: Colors.black,
                                      ),
                                    ),
                                  ),
                                ),
                                InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: (_currentPage < _totalPages &&
                                      !_isLoading)
                                      ? () => setState(() => _currentPage++)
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
                                      color: (_currentPage < _totalPages &&
                                          !_isLoading)
                                          ? Colors.black87
                                          : Colors.black38,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(flex: 2),

                  // 3. BOTÓN "LOGIN POR TEXTO"
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _goBack,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: buttonFgColor,
                        elevation: 0,
                        minimumSize: Size.fromHeight(56 * btnScale),
                        padding: EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 14 * btnScale,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.keyboard_alt_outlined,
                            size: 24 * fScale,
                            color: buttonFgColor,
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Text(
                              'Login por texto',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 18 * fScale,
                                fontWeight: FontWeight.w400,
                                color: buttonFgColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 4. PIE DE PÁGINA COPYRIGHT
          bottomNavigationBar: Container(
            color: _accessibilityInfo.cardColor,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Icon(Icons.copyright, size: 14, color: textCol),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Copyright Seluvis, 2026',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: textCol, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}