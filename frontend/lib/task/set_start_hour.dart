import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/user_accesibility_info.dart';

class SetStartHourPage extends StatefulWidget {
  final DateTime selectedDate;
  final DateTime? initialDateTime;
  final ValueChanged<DateTime>? onConfirmDateTime;

  const SetStartHourPage({
    super.key,
    required this.selectedDate,
    this.initialDateTime,
    this.onConfirmDateTime,
  });

  @override
  State<SetStartHourPage> createState() => _SetStartHourPageState();
}

class _SetStartHourPageState extends State<SetStartHourPage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final ArasaacService _arasaacService = ArasaacService();

  ArasaacPictogram? _pictoHora;

  late int _hourTens;
  late int _hourUnits;
  late int _minuteTens;
  late int _minuteUnits;

  @override
  void initState() {
    super.initState();
    final DateTime base = widget.initialDateTime ?? DateTime.now();
    final int h = base.hour.clamp(0, 23);
    final int m = base.minute.clamp(0, 59);

    _hourTens = h ~/ 10;
    _hourUnits = h % 10;
    _minuteTens = m ~/ 10;
    _minuteUnits = m % 10;

    _loadPictogram();
  }

  Future<void> _loadPictogram() async {
    try {
      final results = await _arasaacService.searchPictograms('hora');
      if (!mounted) return;
      if (results.isNotEmpty) {
        setState(() {
          _pictoHora = results.first;
        });
      }
    } catch (_) {
      // Fallback visual activo si no hay red
    }
  }

  void _stepTimeDigit(int slotIndex, int delta) {
    setState(() {
      int currentHour = (_hourTens * 10) + _hourUnits;
      int currentMinute = (_minuteTens * 10) + _minuteUnits;

      switch (slotIndex) {
        case 0:
          int nextTens = (_hourTens + delta + 3) % 3;
          int nextHour = (nextTens * 10) + _hourUnits;
          if (nextHour > 23) nextHour = 23;
          currentHour = nextHour;
          break;
        case 1:
          currentHour = (currentHour + delta + 24) % 24;
          break;
        case 2:
          int nextMinTens = (_minuteTens + delta + 6) % 6;
          currentMinute = (nextMinTens * 10) + _minuteUnits;
          break;
        case 3:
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
      widget.selectedDate.year,
      widget.selectedDate.month,
      widget.selectedDate.day,
      hour,
      minute,
    );

    if (widget.onConfirmDateTime != null) {
      widget.onConfirmDateTime!(finalDateTime);
    }
    Navigator.pop(context, finalDateTime);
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
                  const SizedBox(height: 22),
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
                  const SizedBox(height: 36),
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