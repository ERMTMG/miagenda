import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/user_accesibility_info.dart';

class SetDurationPage extends StatefulWidget {
  final Duration initialDuration;
  final ValueChanged? onConfirmDuration;

  const SetDurationPage({
    super.key,
    this.initialDuration = const Duration(hours: 1, minutes: 30),
    this.onConfirmDuration,
  });

  @override
  State<SetDurationPage> createState() => _SetDurationPageState();
}

class _SetDurationPageState extends State<SetDurationPage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final ArasaacService _arasaacService = ArasaacService();

  ArasaacPictogram? _pictoDuracion;

  late int _hourTens;
  late int _hourUnits;
  late int _minuteTens;
  late int _minuteUnits;

  @override
  void initState() {
    super.initState();
    final int totalHours = widget.initialDuration.inHours.clamp(0, 99);
    final int mins = (widget.initialDuration.inMinutes % 60).clamp(0, 59);

    _hourTens = totalHours ~/ 10;
    _hourUnits = totalHours % 10;
    _minuteTens = mins ~/ 10;
    _minuteUnits = mins % 10;

    _loadPictogram();
  }

  Future<void> _loadPictogram() async {
    try {
      final results = await _arasaacService.searchPictograms('duración');
      if (!mounted) return;
      if (results.isNotEmpty) {
        setState(() {
          _pictoDuracion = results.first;
        });
      }
    } catch (_) {
      // El fallback visual cubre la interfaz si no hay conexión
    }
  }

  void _stepDigit(int slotIndex, int delta) {
    setState(() {
      switch (slotIndex) {
        case 0: // Decenas de hora (0..9)
          _hourTens = (_hourTens + delta + 10) % 10;
          break;
        case 1: // Unidades de hora (0..9)
          _hourUnits = (_hourUnits + delta + 10) % 10;
          break;
        case 2: // Decenas de minuto (0..5)
          _minuteTens = (_minuteTens + delta + 6) % 6;
          break;
        case 3: // Unidades de minuto (0..9)
          _minuteUnits = (_minuteUnits + delta + 10) % 10;
          break;
      }
    });
  }

  void _confirmSelection() {
    final int hours = (_hourTens * 10) + _hourUnits;
    final int minutes = (_minuteTens * 10) + _minuteUnits;
    final Duration selectedDuration = Duration(hours: hours, minutes: minutes);

    if (selectedDuration == Duration.zero) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecciona una duración mayor que 00:00'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (widget.onConfirmDuration != null) {
      widget.onConfirmDuration!(selectedDuration);
    } else {
      Navigator.pop(context, selectedDuration);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color textCol = _accessibilityInfo.textColor;
        final Color softPill = _accessibilityInfo.softPillColor;
        final Color digitCardBg = _accessibilityInfo.isDarkMode
            ? _accessibilityInfo.cardColor
            : const Color(0xFFD9D9D9);
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.2);

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Seleccionar duración',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 6),

                  // 1. CABECERA: Pictograma reloj duración + "Seleccionar duración"
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (_pictoDuracion != null)
                        Image.network(
                          _pictoDuracion!.imageUrl,
                          width: 105,
                          height: 105,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              _buildFallbackDurationClock(textCol),
                        )
                      else
                        _buildFallbackDurationClock(textCol),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Seleccionar duración',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w400,
                            color: textCol,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 44),

                  // 2. SELECTOR DIGITAL HH : MM (0 1 : 3 0)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: _buildDigitColumn(
                          value: _hourTens,
                          slotIndex: 0,
                          cardBg: digitCardBg,
                          pillColor: softPill,
                          textColor: textCol,
                          btnScale: btnScale,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildDigitColumn(
                          value: _hourUnits,
                          slotIndex: 1,
                          cardBg: digitCardBg,
                          pillColor: softPill,
                          textColor: textCol,
                          btnScale: btnScale,
                        ),
                      ),

                      // Dos puntos centrales ":"
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 11,
                              height: 11,
                              decoration: BoxDecoration(
                                color: softPill,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(height: 22),
                            Container(
                              width: 11,
                              height: 11,
                              decoration: BoxDecoration(
                                color: softPill,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Expanded(
                        child: _buildDigitColumn(
                          value: _minuteTens,
                          slotIndex: 2,
                          cardBg: digitCardBg,
                          pillColor: softPill,
                          textColor: textCol,
                          btnScale: btnScale,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildDigitColumn(
                          value: _minuteUnits,
                          slotIndex: 3,
                          cardBg: digitCardBg,
                          pillColor: softPill,
                          textColor: textCol,
                          btnScale: btnScale,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 150),

                  // 3. BOTONES INFERIORES: Volver (izquierda) + Confirmar (derecha)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const StandardBackButton(),

                      InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _confirmSelection,
                        child: Container(
                          width: 66 * btnScale,
                          height: 66 * btnScale,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.transparent,
                            border: Border.all(
                              color: textCol,
                              width: 3.5,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.arrow_forward_rounded,
                              size: 42,
                              color: textCol,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),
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

  Widget _buildDigitColumn({
    required int value,
    required int slotIndex,
    required Color cardBg,
    required Color pillColor,
    required Color textColor,
    required double btnScale,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Píldora superior de incremento (<< hacia arriba)
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _stepDigit(slotIndex, 1),
          child: Container(
            width: 58,
            height: 30 * btnScale,
            decoration: BoxDecoration(
              color: pillColor,
              borderRadius: BorderRadius.circular(18),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.keyboard_double_arrow_up,
              size: 24,
              color: Colors.black87,
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Caja gris con el dígito grande
        Container(
          height: 92,
          width: double.infinity,
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$value',
              style: TextStyle(
                fontSize: 54,
                fontWeight: FontWeight.w400,
                color: textColor,
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Píldora inferior de decremento (>> hacia abajo)
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _stepDigit(slotIndex, -1),
          child: Container(
            width: 58,
            height: 30 * btnScale,
            decoration: BoxDecoration(
              color: pillColor,
              borderRadius: BorderRadius.circular(18),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.keyboard_double_arrow_down,
              size: 24,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFallbackDurationClock(Color strokeColor) {
    return SizedBox(
      width: 100,
      height: 100,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: strokeColor, width: 3.5),
            ),
          ),
          Icon(
            Icons.schedule_rounded,
            size: 64,
            color: strokeColor,
          ),
          const Text(
            '?',
            style: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.w900,
              color: Color(0xFFD32F2F),
            ),
          ),
        ],
      ),
    );
  }
}