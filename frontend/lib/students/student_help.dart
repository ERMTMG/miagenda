import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../components/back_buttons.dart';
import '../components/custom_app_bar.dart';
import '../components/user_accesibility_info.dart';

class StudentHelpPage extends StatefulWidget {
  final String? taskTitle;
  final int? studentId;
  final String? studentName;
  final VoidCallback? onBackPressed;

  const StudentHelpPage({
    super.key,
    this.taskTitle,
    this.studentId,
    this.studentName,
    this.onBackPressed,
  });

  @override
  State<StudentHelpPage> createState() => _StudentHelpPageState();
}

class _StudentHelpPageState extends State<StudentHelpPage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final ArasaacService _arasaacService = ArasaacService();

  ArasaacPictogram? _pictoAyuda;
  ArasaacPictogram? _pictoProfesor;

  @override
  void initState() {
    super.initState();
    _loadHelpPictograms();
  }

  Future<void> _loadHelpPictograms() async {
    try {
      final results = await Future.wait([
        _arasaacService.searchPictograms('ayuda'),
        _arasaacService.searchPictograms('profesor'),
      ]);
      if (!mounted) return;
      setState(() {
        if (results[0].isNotEmpty) {
          _pictoAyuda = results[0].first;
        }
        if (results[1].isNotEmpty) {
          _pictoProfesor = results[1].first;
        }
      });
    } catch (_) {
      // Fallback visual activo si no hay conexión
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final bool isDark = _accessibilityInfo.isDarkMode;
        final Color bgColor =
        isDark ? _accessibilityInfo.backgroundColor : Colors.white;
        final Color textCol = _accessibilityInfo.textColor;
        final Color footerBg =
        isDark ? _accessibilityInfo.cardColor : const Color(0xFFD9D9D9);
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.25);
        final double fScale = _accessibilityInfo.fontScale;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'No puedo hacer esta tarea',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: StandardBackButton(
                      onPressed: widget.onBackPressed,
                    ),
                  ),

                  const SizedBox(height: 54),

                  // Pictogramas centrales (pedir ayuda + profesor/pizarra)
                  Semantics(
                    image: true,
                    label:
                    'Ilustración de pedir ayuda a un profesor o persona encargada',
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        _buildPictogramSlot(
                          pictogram: _pictoAyuda,
                          fallback: _buildHelpHandsFallback(textCol, btnScale),
                          size: 112 * btnScale,
                        ),
                        const SizedBox(width: 14),
                        _buildPictogramSlot(
                          pictogram: _pictoProfesor,
                          fallback:
                          _buildTeacherBoardFallback(textCol, btnScale),
                          size: 112 * btnScale,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Mensaje principal centrado
                  Text(
                    'Pide ayuda a\nprofesor o\npersona\nencargada!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 32 * fScale,
                      height: 1.15,
                      fontWeight: FontWeight.w400,
                      color: textCol,
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: Container(
            color: footerBg,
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

  Widget _buildPictogramSlot({
    required ArasaacPictogram? pictogram,
    required Widget fallback,
    required double size,
  }) {
    if (pictogram == null) return fallback;

    return SizedBox(
      width: size,
      height: size,
      child: Image.network(
        pictogram.imageUrl,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }

  Widget _buildHelpHandsFallback(Color strokeColor, double btnScale) {
    final double w = 104 * btnScale;
    final double h = 112 * btnScale;

    return SizedBox(
      width: w,
      height: h,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.back_hand_outlined,
                size: 28 * btnScale,
                color: strokeColor,
              ),
              const SizedBox(width: 10),
              Icon(
                Icons.back_hand_outlined,
                size: 28 * btnScale,
                color: strokeColor,
              ),
            ],
          ),
          const SizedBox(height: 2),
          Icon(
            Icons.sentiment_dissatisfied_rounded,
            size: 56 * btnScale,
            color: strokeColor,
          ),
        ],
      ),
    );
  }

  Widget _buildTeacherBoardFallback(Color strokeColor, double btnScale) {
    final double w = 116 * btnScale;
    final double h = 112 * btnScale;

    return SizedBox(
      width: w,
      height: h,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            Icons.accessibility_new_rounded,
            size: 56 * btnScale,
            color: strokeColor,
          ),
          const SizedBox(width: 6),
          Container(
            width: 48 * btnScale,
            height: 36 * btnScale,
            decoration: BoxDecoration(
              color: const Color(0xFF235D3A),
              borderRadius: BorderRadius.circular(3),
              border: Border(
                bottom: BorderSide(
                  color: strokeColor,
                  width: 3,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}