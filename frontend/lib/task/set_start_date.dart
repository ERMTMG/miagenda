import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/user_accesibility_info.dart';

class SetStartDatePage extends StatefulWidget {
  final DateTime? initialDateTime;
  final ValueChanged? onConfirmDateTime;

  const SetStartDatePage({
    super.key,
    this.initialDateTime,
    this.onConfirmDateTime,
  });

  @override
  State<SetStartDatePage> createState() => _SetStartDatePageState();
}

class _SetStartDatePageState extends State<SetStartDatePage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final ArasaacService _arasaacService = ArasaacService();

  ArasaacPictogram? _pictoCalendario;
  ArasaacPictogram? _pictoHora;

  late DateTime _selectedDate;
  late int _hourTens;
  late int _hourUnits;
  late int _minuteTens;
  late int _minuteUnits;

  static const List _weekdays = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  static const List _months = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  @override
  void initState() {
    super.initState();
    final DateTime base = widget.initialDateTime ?? DateTime.now();
    _selectedDate = DateTime(base.year, base.month, base.day);

    final int h = base.hour.clamp(0, 23);
    final int m = base.minute.clamp(0, 59);

    _hourTens = h ~/ 10;
    _hourUnits = h % 10;
    _minuteTens = m ~/ 10;
    _minuteUnits = m % 10;

    _loadPictograms();
  }

  Future<void> _loadPictograms() async {
    try {
      final results = await Future.wait([
        _arasaacService.searchPictograms('calendario'),
        _arasaacService.searchPictograms('hora'),
      ]);

      if (!mounted) return;
      setState(() {
        if (results[0].isNotEmpty) _pictoCalendario = results[0].first;
        if (results[1].isNotEmpty) _pictoHora = results[1].first;
      });
    } catch (_) {
      // Fallbacks visuales activos si no hay red
    }
  }

  void _changeDay(int deltaDays) {
    setState(() {
      _selectedDate = _selectedDate.add(Duration(days: deltaDays));
    });
  }

  void _setQuickDay(int offsetFromToday) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    setState(() {
      _selectedDate = today.add(Duration(days: offsetFromToday));
    });
  }

  bool _isSameDate(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _stepTimeDigit(int slotIndex, int delta) {
    setState(() {
      int currentHour = (_hourTens * 10) + _hourUnits;
      int currentMinute = (_minuteTens * 10) + _minuteUnits;

      switch (slotIndex) {
        case 0: // Decenas de hora (0..2 manteniendo hora <= 23)
          int nextTens = (_hourTens + delta + 3) % 3;
          int nextHour = (nextTens * 10) + _hourUnits;
          if (nextHour > 23) nextHour = 23;
          currentHour = nextHour;
          break;
        case 1: // Unidades de hora (ciclo 00..23)
          currentHour = (currentHour + delta + 24) % 24;
          break;
        case 2: // Decenas de minuto (0..5)
          int nextMinTens = (_minuteTens + delta + 6) % 6;
          currentMinute = (nextMinTens * 10) + _minuteUnits;
          break;
        case 3: // Unidades de minuto (ciclo 00..59)
          currentMinute = (currentMinute + delta + 60) % 60;
          break;
      }

      _hourTens = currentHour ~/ 10;
      _hourUnits = currentHour % 10;
      _minuteTens = currentMinute ~/ 10;
      _minuteUnits = currentMinute % 10;
    });
  }

  void _confirmSelection() {
    final int hour = ((_hourTens * 10) + _hourUnits).clamp(0, 23);
    final int minute = ((_minuteTens * 10) + _minuteUnits).clamp(0, 59);

    final DateTime finalDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      hour,
      minute,
    );

    if (widget.onConfirmDateTime != null) {
      widget.onConfirmDateTime!(finalDateTime);
    } else {
      Navigator.pop(context, finalDateTime);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final dayAfter = today.add(const Duration(days: 2));

    final String weekdayName = _weekdays[_selectedDate.weekday - 1].toString();
    final String monthName = _months[_selectedDate.month - 1].toString();

    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color textCol = _accessibilityInfo.textColor;
        final Color softPill = _accessibilityInfo.softPillColor;
        final Color primary = _accessibilityInfo.primaryColor;
        final Color cardBg = _accessibilityInfo.cardColor;
        final Color digitCardBg = _accessibilityInfo.isDarkMode
            ? _accessibilityInfo.cardColor
            : const Color(0xFFD9D9D9);
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.2);

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Fecha y hora de inicio',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. CABECERA: Pictograma calendario + "Seleccionar día"
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (_pictoCalendario != null)
                        Image.network(
                          _pictoCalendario!.imageUrl,
                          width: 72,
                          height: 72,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.calendar_month_rounded,
                            size: 62,
                            color: textCol,
                          ),
                        )
                      else
                        Icon(
                          Icons.calendar_month_rounded,
                          size: 62,
                          color: textCol,
                        ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Seleccionar día',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w400,
                            color: textCol,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // 2. BOTONES RÁPIDOS DE DÍA (Hoy / Mañana / Pasado)
                  Row(
                    children: [
                      Expanded(
                        child: _buildQuickDayPill(
                          label: 'Hoy',
                          isSelected: _isSameDate(_selectedDate, today),
                          softPill: softPill,
                          cardBg: cardBg,
                          primary: primary,
                          textCol: textCol,
                          btnScale: btnScale,
                          onTap: () => _setQuickDay(0),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildQuickDayPill(
                          label: 'Mañana',
                          isSelected: _isSameDate(_selectedDate, tomorrow),
                          softPill: softPill,
                          cardBg: cardBg,
                          primary: primary,
                          textCol: textCol,
                          btnScale: btnScale,
                          onTap: () => _setQuickDay(1),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _buildQuickDayPill(
                          label: 'Pasado',
                          isSelected: _isSameDate(_selectedDate, dayAfter),
                          softPill: softPill,
                          cardBg: cardBg,
                          primary: primary,
                          textCol: textCol,
                          btnScale: btnScale,
                          onTap: () => _setQuickDay(2),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  // 3. SELECTOR DE FECHA CON FLECHAS GRANDES [ (<<)  Fecha  (>>) ]
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      color: softPill,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => _changeDay(-1),
                          child: Container(
                            width: 52,
                            height: 44 * btnScale,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.keyboard_double_arrow_left,
                              size: 26,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8.0),
                            child: Column(
                              children: [
                                Text(
                                  weekdayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '${_selectedDate.day} de $monthName',
                                    style: const TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${_selectedDate.year}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => _changeDay(1),
                          child: Container(
                            width: 52,
                            height: 44 * btnScale,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.keyboard_double_arrow_right,
                              size: 26,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 4. CABECERA HORA: Pictograma reloj + "Seleccionar hora"
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (_pictoHora != null)
                        Image.network(
                          _pictoHora!.imageUrl,
                          width: 72,
                          height: 72,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.access_time_rounded,
                            size: 62,
                            color: textCol,
                          ),
                        )
                      else
                        Icon(
                          Icons.access_time_rounded,
                          size: 62,
                          color: textCol,
                        ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Seleccionar hora',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w400,
                            color: textCol,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // 5. SELECTOR DIGITAL DE HORA HH : MM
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
                            const SizedBox(height: 20),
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

                  const SizedBox(height: 32),

                  // 6. BOTONES INFERIORES: Volver + Confirmar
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

          // 7. PIE DE PÁGINA COPYRIGHT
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

  Widget _buildQuickDayPill({
    required String label,
    required bool isSelected,
    required Color softPill,
    required Color cardBg,
    required Color primary,
    required Color textCol,
    required double btnScale,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        constraints: BoxConstraints(minHeight: 38 * btnScale),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? primary : softPill,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.black87 : Colors.transparent,
            width: 1.5,
          ),
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? Colors.white : Colors.black87,
            ),
          ),
        ),
      ),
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
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _stepTimeDigit(slotIndex, 1),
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
        const SizedBox(height: 8),
        Container(
          height: 80,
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
                fontSize: 48,
                fontWeight: FontWeight.w400,
                color: textColor,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _stepTimeDigit(slotIndex, -1),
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
}