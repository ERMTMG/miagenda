import 'package:flutter/material.dart';
import 'api/class_service.dart';
import 'components/custom_app_bar.dart';
import 'components/user_accesibility_info.dart';
import 'accesible_login.dart';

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
  final ClassService _classService = ClassService();

  List _classes = [];
  bool _isLoading = true;
  int _currentPage = 1;
  int _totalPages = 1;
  static const int _itemsPerPage = 3;

  static final List _mockClasses = [
    {'id': 1, 'name': 'Clase 1', 'studentsCount': 8},
    {'id': 2, 'name': 'Clase 2', 'studentsCount': 10},
    {'id': 3, 'name': 'Clase 3', 'studentsCount': 5},
  ];

  @override
  void initState() {
    super.initState();
    _loadClasses(page: 1);
  }

  Future<void> _loadClasses({required int page}) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final rawClasses = await _classService.getClasses(
        page,
        pageSize: _itemsPerPage,
      );

      final List enrichedClasses = await Future.wait(
        rawClasses.map((item) async {
          final Map<String, dynamic> classMap =
          Map<String, dynamic>.from(item as Map);
          final int? classId = (classMap['id'] as num?)?.toInt();

          if (classMap['studentsCount'] == null &&
              classMap['membersCount'] == null &&
              classMap['memberCount'] == null &&
              classId != null) {
            final members = await _classService.getMiembrosClase(classId);
            classMap['studentsCount'] = members.length;
          } else {
            classMap['studentsCount'] = classMap['studentsCount'] ??
                classMap['membersCount'] ??
                classMap['memberCount'] ??
                0;
          }

          return classMap;
        }),
      );

      if (!mounted) return;
      setState(() {
        if (enrichedClasses.isNotEmpty) {
          _classes = enrichedClasses;
          _currentPage = page;
          _totalPages =
          _classService.totalPages > 0 ? _classService.totalPages : 1;
        } else {
          _classes = _mockClasses
              .map((c) => Map<String, dynamic>.from(c as Map))
              .toList();
          _currentPage = 1;
          _totalPages = 1;
        }
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _classes = _mockClasses
            .map((c) => Map<String, dynamic>.from(c as Map))
            .toList();
        _currentPage = 1;
        _totalPages = 1;
        _isLoading = false;
      });
    }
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
        builder: (context) => const AccessibleLoginPage(),
      ),
    );
  }

  void _goBack() {
    if (widget.onBackTap != null) {
      widget.onBackTap!();
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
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
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.25);
        final double fScale = _accessibilityInfo.fontScale;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Elegir mi clase',
            showProfileIcon: true,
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
                        // Cabecera con birrete a la izquierda y "Mis clases" centrado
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

                        // Contenido de las 3 tarjetas
                        if (_isLoading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 36.0),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: List.generate(_itemsPerPage, (index) {
                              if (index >= _classes.length) {
                                return const Expanded(child: SizedBox.shrink());
                              }

                              final classItem =
                              _classes[index] as Map<String, dynamic>;
                              final String className =
                                  classItem['className']?.toString() ??
                                      classItem['name']?.toString() ??
                                      'Clase ${index + 1}';
                              final int count =
                                  (classItem['studentsCount'] as num?)
                                      ?.toInt() ??
                                      0;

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
                                      ? () =>
                                      _loadClasses(page: _currentPage - 1)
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
                                      ? () =>
                                      _loadClasses(page: _currentPage + 1)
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

                  // 3. BOTÓN CIRCULAR DE VOLVER ATRÁS ABAJO A LA IZQUIERDA
                  Align(
                    alignment: Alignment.centerLeft,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _goBack,
                      child: Container(
                        width: 56 * btnScale,
                        height: 56 * btnScale,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: textCol,
                            width: 3.0,
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.refresh_rounded,
                            size: 36 * btnScale,
                            color: textCol,
                          ),
                        ),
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