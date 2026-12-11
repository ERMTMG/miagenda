import 'package:flutter/material.dart';
import '../components/back_buttons.dart';
import '../components/custom_app_bar.dart';
import '../components/user_accesibility_info.dart';
import 'absence_item.dart';

class AbsencesPage extends StatefulWidget {
  final List<AbsenceItem> initialAbsences;
  final int? studentId;
  final String? studentName;
  final ValueChanged<List<AbsenceItem>>? onAbsencesChanged;

  const AbsencesPage({
    super.key,
    this.initialAbsences = const [],
    this.studentId,
    this.studentName,
    this.onAbsencesChanged,
  });

  @override
  State<AbsencesPage> createState() => _AbsencesPageState();
}

class _AbsencesPageState extends State<AbsencesPage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  late List<AbsenceItem> _absences;

  @override
  void initState() {
    super.initState();
    _absences = List<AbsenceItem>.from(widget.initialAbsences);
  }

  void _removeAbsence(int index) {
    if (index < 0 || index >= _absences.length) return;
    setState(() {
      _absences.removeAt(index);
    });
    widget.onAbsencesChanged?.call(List<AbsenceItem>.unmodifiable(_absences));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.isDarkMode
            ? _accessibilityInfo.backgroundColor
            : Colors.white;
        final Color textCol = _accessibilityInfo.textColor;
        final Color panelBg = _accessibilityInfo.isDarkMode
            ? _accessibilityInfo.cardColor
            : const Color(0xFFD9D9D9);
        final Color pillBg = _accessibilityInfo.isDarkMode
            ? Color.alphaBlend(
          _accessibilityInfo.primaryColor.withValues(alpha: 0.24),
          _accessibilityInfo.cardColor,
        )
            : const Color(0xFFD3C5CE);
        final Color whiteBubbleBg =
        _accessibilityInfo.isDarkMode ? bgColor : Colors.white;
        final double fScale = _accessibilityInfo.fontScale;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Faltas',
          ),
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 460),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
                      decoration: BoxDecoration(
                        color: panelBg,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Cabecera: "Faltas" + contador "n"
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: pillBg,
                              borderRadius: BorderRadius.circular(26),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  'Faltas',
                                  style: TextStyle(
                                    fontSize: 24 * fScale,
                                    fontWeight: FontWeight.w400,
                                    color: textCol,
                                  ),
                                ),
                                const SizedBox(width: 18),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: whiteBubbleBg,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '${_absences.length}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 16 * fScale,
                                        fontWeight: FontWeight.w400,
                                        color: textCol,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Lista de objetos AbsenceItem
                          if (_absences.isNotEmpty)
                            ...List.generate(_absences.length, (index) {
                              final AbsenceItem item = _absences[index];
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildAbsenceRow(
                                  item: item,
                                  pillBg: pillBg,
                                  whiteBubbleBg: whiteBubbleBg,
                                  textCol: textCol,
                                  fScale: fScale,
                                  onDelete: () => _removeAbsence(index),
                                ),
                              );
                            })
                          else
                            _buildEmptyPlaceholderRow(
                              pillBg: pillBg,
                              whiteBubbleBg: whiteBubbleBg,
                              textCol: textCol,
                              fScale: fScale,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Botón inferior izquierdo Volver
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 4, 18, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: StandardBackButton(),
                  ),
                ),
              ],
            ),
          ),

          // Pie de página Copyright
          bottomNavigationBar: Container(
            color: panelBg,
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

  Widget _buildAbsenceRow({
    required AbsenceItem item,
    required Color pillBg,
    required Color whiteBubbleBg,
    required Color textCol,
    required double fScale,
    required VoidCallback onDelete,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      decoration: BoxDecoration(
        color: pillBg,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
              decoration: BoxDecoration(
                color: whiteBubbleBg,
                borderRadius: BorderRadius.circular(22),
              ),
              alignment: Alignment.center,
              child: Text(
                item.absenceDateLabel,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14 * fScale,
                  height: 1.2,
                  fontWeight: FontWeight.w400,
                  color: textCol,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 20),
              decoration: BoxDecoration(
                color: whiteBubbleBg,
                borderRadius: BorderRadius.circular(22),
              ),
              alignment: Alignment.center,
              child: Text(
                item.className,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14 * fScale,
                  fontWeight: FontWeight.w400,
                  color: textCol,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            onPressed: onDelete,
            tooltip: 'Eliminar falta',
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 32,
              color: textCol,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyPlaceholderRow({
    required Color pillBg,
    required Color whiteBubbleBg,
    required Color textCol,
    required double fScale,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      decoration: BoxDecoration(
        color: pillBg,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
              decoration: BoxDecoration(
                color: whiteBubbleBg,
                borderRadius: BorderRadius.circular(22),
              ),
              alignment: Alignment.center,
              child: Text(
                'Falta del dia\ndd/mm/yyyy',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14 * fScale,
                  height: 1.2,
                  fontWeight: FontWeight.w400,
                  color: textCol,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 4,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 20),
              decoration: BoxDecoration(
                color: whiteBubbleBg,
                borderRadius: BorderRadius.circular(22),
              ),
              alignment: Alignment.center,
              child: Text(
                'Clase',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14 * fScale,
                  fontWeight: FontWeight.w400,
                  color: textCol,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Icon(
              Icons.delete_outline_rounded,
              size: 32,
              color: textCol,
            ),
          ),
        ],
      ),
    );
  }
}