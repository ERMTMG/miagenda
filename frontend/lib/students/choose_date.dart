import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../components/custom_app_bar.dart';
import '../components/user_accesibility_info.dart';

class ChooseDatePage extends StatefulWidget {
  final ValueChanged<DateTime>? onConfirmDate;

  const ChooseDatePage({
    super.key,
    this.onConfirmDate,
  });

  @override
  State<ChooseDatePage> createState() => _ChooseDatePageState();
}

class _ChooseDatePageState extends State<ChooseDatePage> {
  final ArasaacService _arasaacService = ArasaacService();
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();

  ArasaacPictogram? _pictoCalendario;

  static const List<String> _weekDays = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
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

  int _selectedWeekdayIndex = 0; // 0 = L
  int _selectedMonthIndex = 0; // 0 = Enero
  int _selectedDay = 27;
  int _selectedYear = 2026;

  @override
  void initState() {
    super.initState();
    _loadPictograms();
  }

  Future<void> _loadPictograms() async {
    try {
      final results = await _arasaacService.searchPictograms('calendario');
      if (!mounted) return;
      if (results.isNotEmpty) {
        setState(() {
          _pictoCalendario = results.first;
        });
      }
    } catch (_) {
      // Fallback visual si no hay conexión
    }
  }

  int _daysInMonth(int year, int month1Based) {
    return DateUtils.getDaysInMonth(year, month1Based);
  }

  void _changeWeekday(int delta) {
    setState(() {
      _selectedWeekdayIndex = (_selectedWeekdayIndex + delta) % _weekDays.length;
      if (_selectedWeekdayIndex < 0) {
        _selectedWeekdayIndex += _weekDays.length;
      }
    });
  }

  void _changeMonth(int delta) {
    setState(() {
      _selectedMonthIndex = (_selectedMonthIndex + delta) % _months.length;
      if (_selectedMonthIndex < 0) {
        _selectedMonthIndex += _months.length;
      }
      final int maxDays = _daysInMonth(_selectedYear, _selectedMonthIndex + 1);
      if (_selectedDay > maxDays) {
        _selectedDay = maxDays;
      }
    });
  }

  void _changeDay(int delta) {
    setState(() {
      final int maxDays = _daysInMonth(_selectedYear, _selectedMonthIndex + 1);
      int nextDay = _selectedDay + delta;
      if (nextDay < 1) nextDay = maxDays;
      if (nextDay > maxDays) nextDay = 1;
      _selectedDay = nextDay;
    });
  }

  void _changeYear(int delta) {
    setState(() {
      _selectedYear = (_selectedYear + delta).clamp(1950, 2100);
      final int maxDays = _daysInMonth(_selectedYear, _selectedMonthIndex + 1);
      if (_selectedDay > maxDays) {
        _selectedDay = maxDays;
      }
    });
  }

  void _confirmDate() {
    final selectedDate = DateTime(
      _selectedYear,
      _selectedMonthIndex + 1,
      _selectedDay,
    );
    if (widget.onConfirmDate != null) {
      widget.onConfirmDate!(selectedDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color textCol = _accessibilityInfo.textColor;
        final Color pillBg = _accessibilityInfo.isDarkMode
            ? _accessibilityInfo.cardColor
            : const Color(0xFFE6E1DF);

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Elegir fecha',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 6),

                  // TÍTULO PRINCIPAL "Hoy es..."
                  Text(
                    'Hoy es...',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w400,
                      color: textCol,
                    ),
                  ),

                  const SizedBox(height: 22),

                  // 1. DÍA DE LA SEMANA
                  _buildSelectorSection(
                    label: 'Día de la semana',
                    textColor: textCol,
                    pillBackground: pillBg,
                    onPrevious: () => _changeWeekday(-1),
                    onNext: () => _changeWeekday(1),
                    centerContent: _buildWeekdayStrip(),
                  ),

                  const SizedBox(height: 18),

                  // 2. MES DEL AÑO
                  _buildSelectorSection(
                    label: 'Mes del año',
                    textColor: textCol,
                    pillBackground: pillBg,
                    onPrevious: () => _changeMonth(-1),
                    onNext: () => _changeMonth(1),
                    centerContent: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_pictoCalendario != null)
                          Image.network(
                            _pictoCalendario!.imageUrl,
                            width: 46,
                            height: 46,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Icon(
                              Icons.calendar_month_outlined,
                              size: 40,
                              color: textCol,
                            ),
                          )
                        else
                          Icon(
                            Icons.calendar_month_outlined,
                            size: 40,
                            color: textCol,
                          ),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(
                            _months[_selectedMonthIndex],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w400,
                              color: textCol,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 3. DÍA DEL MES
                  _buildSelectorSection(
                    label: 'Día del mes',
                    textColor: textCol,
                    pillBackground: pillBg,
                    onPrevious: () => _changeDay(-1),
                    onNext: () => _changeDay(1),
                    centerContent: Text(
                      '$_selectedDay',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w400,
                        color: textCol,
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // 4. AÑO
                  _buildSelectorSection(
                    label: 'Año',
                    textColor: textCol,
                    pillBackground: pillBg,
                    onPrevious: () => _changeYear(-1),
                    onNext: () => _changeYear(1),
                    centerContent: Text(
                      '$_selectedYear',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w400,
                        color: textCol,
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // BOTÓN CIRCULAR GRANDE CON FLECHA DE CONFIRMACIÓN ABAJO A LA DERECHA
                  Align(
                    alignment: Alignment.centerRight,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _confirmDate,
                      child: Container(
                        width: 78 * _accessibilityInfo.buttonScale.clamp(0.9, 1.2),
                        height: 78 * _accessibilityInfo.buttonScale.clamp(0.9, 1.2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.transparent,
                          border: Border.all(
                            color: textCol,
                            width: 4.0,
                          ),
                        ),
                        child: Center(
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            size: 48,
                            color: textCol,
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),

          // PIE DE PÁGINA COPYRIGHT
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

  /// Tira pictográfica L M X J V S D con el día activo resaltado en amarillo lima y borde grueso
  Widget _buildWeekdayStrip() {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(_weekDays.length, (index) {
          final bool isSelected = _selectedWeekdayIndex == index;
          final bool isWeekend = index >= 5; // S y D en rojo, L-V en azul
          final Color letterColor =
          isWeekend ? const Color(0xFFD32F2F) : const Color(0xFF1976D2);

          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedWeekdayIndex = index;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: isSelected ? 36 : 26,
              height: isSelected ? 38 : 28,
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFD4E127) : Colors.white,
                border: Border.all(
                  color: Colors.black,
                  width: isSelected ? 2.5 : 1.2,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                _weekDays[index],
                style: TextStyle(
                  fontSize: isSelected ? 20 : 14,
                  fontWeight: FontWeight.w700,
                  color: letterColor,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  /// Bloque genérico: Título centrado arriba + [ << ] [ Píldora central ] [ >> ]
  Widget _buildSelectorSection({
    required String label,
    required Color textColor,
    required Color pillBackground,
    required VoidCallback onPrevious,
    required VoidCallback onNext,
    required Widget centerContent,
  }) {
    final double scale = _accessibilityInfo.buttonScale.clamp(0.85, 1.25);

    return Column(
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w400,
            color: textColor,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            // Flecha izquierda <<
            _buildArrowPill(
              icon: Icons.keyboard_double_arrow_left,
              onTap: onPrevious,
              scale: scale,
            ),
            const SizedBox(width: 10),

            // Píldora central
            Expanded(
              child: Container(
                constraints: BoxConstraints(minHeight: 54 * scale),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: pillBackground,
                  borderRadius: BorderRadius.circular(30),
                ),
                alignment: Alignment.center,
                child: centerContent,
              ),
            ),
            const SizedBox(width: 10),

            // Flecha derecha >>
            _buildArrowPill(
              icon: Icons.keyboard_double_arrow_right,
              onTap: onNext,
              scale: scale,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildArrowPill({
    required IconData icon,
    required VoidCallback onTap,
    required double scale,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        width: 44 * scale,
        height: 32 * scale,
        decoration: BoxDecoration(
          color: Colors.grey[350],
          borderRadius: BorderRadius.circular(20),
        ),
        alignment: Alignment.center,
        child: Icon(
          icon,
          size: 20 * scale,
          color: Colors.black87,
        ),
      ),
    );
  }
}