import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/user_accesibility_info.dart';

class ChooseEmotionPage extends StatefulWidget {
  final ValueChanged<String>? onFinishEmotion;

  const ChooseEmotionPage({
    super.key,
    this.onFinishEmotion,
  });

  @override
  State<ChooseEmotionPage> createState() => _ChooseEmotionPageState();
}

class _ChooseEmotionPageState extends State<ChooseEmotionPage> {
  final ArasaacService _arasaacService = ArasaacService();
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();

  final List<ArasaacPictogram?> _emotionPictograms = List.filled(6, null);
  ArasaacPictogram? _pictoAcabar;

  int? _selectedEmotionIndex;

  static const List _emotions = [
  {
  'name': 'Alegría',
  'query': 'alegría',
  'fallbackIcon': Icons.sentiment_very_satisfied_outlined,
  },
  {
  'name': 'Aburrido',
  'query': 'aburrido',
  'fallbackIcon': Icons.sentiment_neutral_outlined,
  },
  {
  'name': 'Cansancio',
  'query': 'cansancio',
  'fallbackIcon': Icons.bedtime_outlined,
  },
  {
  'name': 'Miedo',
  'query': 'miedo',
  'fallbackIcon': Icons.sentiment_dissatisfied_outlined,
  },
  {
  'name': 'Enfado',
  'query': 'enfado',
  'fallbackIcon': Icons.mood_bad_outlined,
  },
  {
  'name': 'Tristeza',
  'query': 'tristeza',
  'fallbackIcon': Icons.sentiment_very_dissatisfied_outlined,
  },
  ];

  @override
  void initState() {
    super.initState();
    _loadPictograms();
  }

  Future<void> _loadPictograms() async {
    try {
      final emotionFutures = _emotions
          .map((e) => _arasaacService.searchPictograms(e['query'] as String))
          .toList();

      final results = await Future.wait([
        ...emotionFutures,
        _arasaacService.searchPictograms('acabar'),
      ]);

      if (!mounted) return;
      setState(() {
        for (int i = 0; i < _emotions.length; i++) {
          if (results[i].isNotEmpty) {
            _emotionPictograms[i] = results[i].first;
          }
        }
        if (results.last.isNotEmpty) {
          _pictoAcabar = results.last.first;
        }
      });
    } catch (_) {
      // Si falla la conexión, los iconos fallback cubren la interfaz
    }
  }

  void _confirmSelection() {
    if (_selectedEmotionIndex == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, selecciona cómo te sientes primero'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final String chosenEmotion =
    _emotions[_selectedEmotionIndex!]['name'] as String;
    if (widget.onFinishEmotion != null) {
      widget.onFinishEmotion!(chosenEmotion);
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
            title: 'Elegir emoción',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 22.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),

                  // 1. PREGUNTA PRINCIPAL "¿Qué sientes ahora?"
                  Text(
                    '¿Qué sientes ahora?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w400,
                      color: textCol,
                    ),
                  ),

                  const SizedBox(height: 22),

                  // 2. CUADRÍCULA 2x3 DE EMOCIONES
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _emotions.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 26,
                      mainAxisSpacing: 16,
                      childAspectRatio: 0.88,
                    ),
                    itemBuilder: (context, index) {
                      final emotion = _emotions[index];
                      final ArasaacPictogram? picto = _emotionPictograms[index];
                      final bool isSelected = _selectedEmotionIndex == index;

                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedEmotionIndex = index;
                          });
                        },
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Expanded(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: cardBg,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected
                                        ? primary
                                        : Colors.transparent,
                                    width: 4.0,
                                  ),
                                  boxShadow: isSelected
                                      ? [
                                    BoxShadow(
                                      color:
                                      primary.withValues(alpha: 0.3),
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
                                      emotion['fallbackIcon'] as IconData,
                                      size: 64,
                                      color: textCol,
                                    ),
                                  )
                                      : Icon(
                                    emotion['fallbackIcon'] as IconData,
                                    size: 64,
                                    color: textCol,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              emotion['name'] as String,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: textCol,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 22),

                  // 3. FILA INFERIOR: Volver (izquierda) + Acabar con pictograma (derecha)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8.0),
                        child: StandardBackButton(),
                      ),

                      InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: _confirmSelection,
                        child: Padding(
                          padding: const EdgeInsets.all(6.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (_pictoAcabar != null)
                                Image.network(
                                  _pictoAcabar!.imageUrl,
                                  width: 68 * btnScale,
                                  height: 58 * btnScale,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 56 * btnScale,
                                    color: textCol,
                                  ),
                                )
                              else
                                Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 56 * btnScale,
                                  color: textCol,
                                ),
                              const SizedBox(height: 2),
                              Text(
                                'Acabar',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w400,
                                  color: textCol,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 6),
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