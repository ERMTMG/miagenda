import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/user_accesibility_info.dart';
import 'set_start_hour.dart';

class SetStartDatePage extends StatefulWidget {
  final DateTime? initialDateTime;
  final ValueChanged<DateTime>? onConfirmDateTime;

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

  late DateTime _selectedDate;
  late DateTime _initialTimeSource;

  static const List<String> _weekdays = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  static const List<String> _months = [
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
    _initialTimeSource = base;
    _selectedDate = DateTime(base.year, base.month, base.day);
    _loadPictogram();
  }

  Future<void> _loadPictogram() async {
    try {
      final results = await _arasaacService.searchPictograms('calendario');
      if (!mounted) return;
      if (results.isNotEmpty) {
        setState(() {
          _pictoCalendario = results.first;
        });
      }
    } catch (_) {
      // Fallback visual activo si no hay red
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

  Future<void> _goToHourSelection() async {
    final DateTime dateWithInitialTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _initialTimeSource.hour,
      _initialTimeSource.minute,
    );

    final dynamic result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SetStartHourPage(
          selectedDate: _selectedDate,
          initialDateTime: dateWithInitialTime,
          onConfirmDateTime: widget.onConfirmDateTime,
        ),
      ),
    );

    if (result is DateTime && mounted) {
      if (widget.onConfirmDateTime != null) {
        widget.onConfirmDateTime!(result);
      } else {
        Navigator.pop(context, result);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final dayAfter = today.add(const Duration(days: 2));

    final String weekdayName = _weekdays[_selectedDate.weekday - 1];
    final String monthName = _months[_selectedDate.month - 1];

    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color textCol = _accessibilityInfo.textColor;
        final Color softPill = _accessibilityInfo.softPillColor;
        final Color primary = _accessibilityInfo.primaryColor;
        final Color cardBg = _accessibilityInfo.cardColor;
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.2);

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Fecha y hora de inicio',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding:
              const EdgeInsets.symmetric(horizontal: 20.0, vertical: 14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                  const SizedBox(height: 14),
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
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 14),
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
                            padding:
                            const EdgeInsets.symmetric(horizontal: 8.0),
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
                  const SizedBox(height: 36),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const StandardBackButton(),
                      InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _goToHourSelection,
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
          bottomNavigationBar: Container(
            color: _accessibilityInfo.cardColor,
            padding:
            const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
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
}