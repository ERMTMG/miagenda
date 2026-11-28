import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/user_accesibility_info.dart';

class ChooseWeatherPage extends StatefulWidget {
  final ValueChanged<String>? onConfirmWeather;

  const ChooseWeatherPage({
    super.key,
    this.onConfirmWeather,
  });

  @override
  State<ChooseWeatherPage> createState() => _ChooseWeatherPageState();
}

class _ChooseWeatherPageState extends State<ChooseWeatherPage> {
  final ArasaacService _arasaacService = ArasaacService();
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();

  ArasaacPictogram? _pictoTiempoCabecera;
  ArasaacPictogram? _pictoSoleado;
  ArasaacPictogram? _pictoNublado;
  ArasaacPictogram? _pictoLluvia;
  ArasaacPictogram? _pictoViento;

  int? _selectedWeatherIndex;

  static const List _weatherOptions = [
  {
  'name': 'Soleado',
  'fallbackIcon': Icons.wb_sunny_rounded,
  'fallbackColor': Color(0xFFFFD600),
  },
  {
  'name': 'Nublado',
  'fallbackIcon': Icons.cloud_outlined,
  'fallbackColor': Color(0xFF78909C),
  },
  {
  'name': 'Lluvioso',
  'fallbackIcon': Icons.grain_rounded,
  'fallbackColor': Color(0xFF29B6F6),
  },
  {
  'name': 'Ventoso',
  'fallbackIcon': Icons.air_rounded,
  'fallbackColor': Color(0xFF66BB6A),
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
        _arasaacService.searchPictograms('qué tiempo hace'),
        _arasaacService.searchPictograms('soleado'),
        _arasaacService.searchPictograms('nublado'),
        _arasaacService.searchPictograms('lluvia'),
        _arasaacService.searchPictograms('viento'),
      ]);

      if (!mounted) return;
      setState(() {
        if (results[0].isNotEmpty) _pictoTiempoCabecera = results[0].first;
        if (results[1].isNotEmpty) _pictoSoleado = results[1].first;
        if (results[2].isNotEmpty) _pictoNublado = results[2].first;
        if (results[3].isNotEmpty) _pictoLluvia = results[3].first;
        if (results[4].isNotEmpty) _pictoViento = results[4].first;
      });
    } catch (_) {
      // Si falla la red, los iconos fallback cubren la interfaz
    }
  }

  ArasaacPictogram? _getWeatherPictogram(int index) {
    switch (index) {
      case 0:
        return _pictoSoleado;
      case 1:
        return _pictoNublado;
      case 2:
        return _pictoLluvia;
      case 3:
        return _pictoViento;
      default:
        return null;
    }
  }

  void _confirmSelection() {
    if (_selectedWeatherIndex == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecciona el tiempo primero'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final String chosenWeather =
    _weatherOptions[_selectedWeatherIndex!]['name'] as String;
    if (widget.onConfirmWeather != null) {
      widget.onConfirmWeather!(chosenWeather);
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
            title: 'Elegir tiempo',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),

                  // 1. CABECERA: Pictograma meteorológico + "¿Qué tiempo hace?"
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (_pictoTiempoCabecera != null)
                        Image.network(
                          _pictoTiempoCabecera!.imageUrl,
                          width: 96,
                          height: 96,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              _buildFallbackWeatherHeaderIcon(textCol),
                        )
                      else
                        _buildFallbackWeatherHeaderIcon(textCol),
                      const SizedBox(width: 16),
                      Flexible(
                        child: Text(
                          '¿Qué tiempo\nhace?',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 25,
                            height: 1.2,
                            fontWeight: FontWeight.w400,
                            color: textCol,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // 2. CUADRÍCULA 2x2 DEL TIEMPO (Soleado, Nublado, Lluvia, Viento)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _weatherOptions.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 22,
                      mainAxisSpacing: 22,
                      childAspectRatio: 0.96,
                    ),
                    itemBuilder: (context, index) {
                      final weather = _weatherOptions[index];
                      final ArasaacPictogram? picto = _getWeatherPictogram(index);
                      final bool isSelected = _selectedWeatherIndex == index;

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedWeatherIndex = index;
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
                                ? ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                picto.imageUrl,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(
                                  weather['fallbackIcon'] as IconData,
                                  size: 76,
                                  color: weather['fallbackColor'] as Color,
                                ),
                              ),
                            )
                                : Icon(
                              weather['fallbackIcon'] as IconData,
                              size: 76,
                              color: weather['fallbackColor'] as Color,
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

  Widget _buildFallbackWeatherHeaderIcon(Color iconColor) {
    return SizedBox(
      width: 92,
      height: 92,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned(
            top: 4,
            left: 4,
            child: Icon(Icons.grain_rounded, size: 32, color: Colors.lightBlue),
          ),
          const Positioned(
            top: 4,
            right: 4,
            child: Icon(Icons.wb_sunny_rounded, size: 32, color: Colors.amber),
          ),
          const Positioned(
            bottom: 4,
            left: 4,
            child: Icon(Icons.air_rounded, size: 32, color: Colors.green),
          ),
          Positioned(
            bottom: 4,
            right: 4,
            child: Icon(Icons.cloud_outlined, size: 32, color: iconColor),
          ),
          Text(
            '?',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: iconColor,
            ),
          ),
        ],
      ),
    );
  }
}