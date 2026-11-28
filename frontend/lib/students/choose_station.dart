import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/user_accesibility_info.dart';

class ChooseSeasonPage extends StatefulWidget {
  final ValueChanged<String>? onConfirmSeason;

  const ChooseSeasonPage({
    super.key,
    this.onConfirmSeason,
  });

  @override
  State<ChooseSeasonPage> createState() => _ChooseSeasonPageState();
}

class _ChooseSeasonPageState extends State<ChooseSeasonPage> {
  final ArasaacService _arasaacService = ArasaacService();
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();

  ArasaacPictogram? _pictoEstaciones;
  ArasaacPictogram? _pictoVerano;
  ArasaacPictogram? _pictoPrimavera;
  ArasaacPictogram? _pictoOtono;
  ArasaacPictogram? _pictoInvierno;

  int? _selectedSeasonIndex;

  static const List _seasons = [
  {
  'name': 'Verano',
  'fallbackIcon': Icons.wb_sunny_outlined,
  'fallbackColor': Color(0xFFFFD600),
  },
  {
  'name': 'Primavera',
  'fallbackIcon': Icons.local_florist_outlined,
  'fallbackColor': Color(0xFFE91E63),
  },
  {
  'name': 'Otoño',
  'fallbackIcon': Icons.eco_outlined,
  'fallbackColor': Color(0xFFA0522D),
  },
  {
  'name': 'Invierno',
  'fallbackIcon': Icons.ac_unit_rounded,
  'fallbackColor': Color(0xFF2196F3),
  },
  ];

  @override
  void initState() {
    super.initState();
    _loadPictograms();
  }

  Future<void> _loadPictograms() async {
    try {
      final results = await Future.wait([
        _arasaacService.searchPictograms('estaciones del año'),
        _arasaacService.searchPictograms('verano'),
        _arasaacService.searchPictograms('primavera'),
        _arasaacService.searchPictograms('otoño'),
        _arasaacService.searchPictograms('invierno'),
      ]);

      if (!mounted) return;
      setState(() {
        if (results[0].isNotEmpty) _pictoEstaciones = results[0].first;
        if (results[1].isNotEmpty) _pictoVerano = results[1].first;
        if (results[2].isNotEmpty) _pictoPrimavera = results[2].first;
        if (results[3].isNotEmpty) _pictoOtono = results[3].first;
        if (results[4].isNotEmpty) _pictoInvierno = results[4].first;
      });
    } catch (_) {
      // Los iconos fallback cubren la interfaz si no hay conexión
    }
  }

  ArasaacPictogram? _getSeasonPictogram(int index) {
    switch (index) {
      case 0:
        return _pictoVerano;
      case 1:
        return _pictoPrimavera;
      case 2:
        return _pictoOtono;
      case 3:
        return _pictoInvierno;
      default:
        return null;
    }
  }

  void _confirmSelection() {
    if (_selectedSeasonIndex == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecciona una estación primero'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final String chosenSeason = _seasons[_selectedSeasonIndex!]['name'] as String;
    if (widget.onConfirmSeason != null) {
      widget.onConfirmSeason!(chosenSeason);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color textCol = _accessibilityInfo.textColor;
        final Color cardBg = _accessibilityInfo.isDarkMode
            ? _accessibilityInfo.cardColor
            : const Color(0xFFE6E1DF);
        final Color primary = _accessibilityInfo.primaryColor;
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.9, 1.2);

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Elegir estación',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),

                  // 1. CABECERA: Pictograma 4 estaciones + "¿En qué estación estamos?"
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (_pictoEstaciones != null)
                        Image.network(
                          _pictoEstaciones!.imageUrl,
                          width: 96,
                          height: 96,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              _buildFallbackFourSeasonsIcon(textCol),
                        )
                      else
                        _buildFallbackFourSeasonsIcon(textCol),
                      const SizedBox(width: 16),
                      Flexible(
                        child: Text(
                          '¿En qué\nestación\nestamos?',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            height: 1.2,
                            fontWeight: FontWeight.w400,
                            color: textCol,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // 2. CUADRÍCULA 2x2 DE ESTACIONES (Verano, Primavera, Otoño, Invierno)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _seasons.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 22,
                      mainAxisSpacing: 22,
                      childAspectRatio: 0.96,
                    ),
                    itemBuilder: (context, index) {
                      final season = _seasons[index];
                      final ArasaacPictogram? picto = _getSeasonPictogram(index);
                      final bool isSelected = _selectedSeasonIndex == index;

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedSeasonIndex = index;
                          });
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: isSelected ? primary : Colors.transparent,
                              width: 4.0,
                            ),
                            boxShadow: isSelected
                                ? [
                              BoxShadow(
                                color: primary.withValues(alpha: 0.3),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ]
                                : null,
                          ),
                          child: Center(
                            child: picto != null
                                ? Image.network(
                              picto.imageUrl,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => Icon(
                                season['fallbackIcon'] as IconData,
                                size: 76,
                                color: season['fallbackColor'] as Color,
                              ),
                            )
                                : Icon(
                              season['fallbackIcon'] as IconData,
                              size: 76,
                              color: season['fallbackColor'] as Color,
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 32),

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
                          width: 78 * btnScale,
                          height: 78 * btnScale,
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

  Widget _buildFallbackFourSeasonsIcon(Color borderColor) {
    return Container(
      width: 92,
      height: 92,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        border: Border.all(color: borderColor, width: 1.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Icon(Icons.ac_unit_rounded, size: 28, color: Colors.lightBlue),
              Icon(Icons.eco_outlined, size: 28, color: Color(0xFFA0522D)),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Icon(Icons.local_florist_outlined, size: 28, color: Colors.pink),
              Icon(Icons.wb_sunny_outlined, size: 28, color: Colors.amber),
            ],
          ),
        ],
      ),
    );
  }
}