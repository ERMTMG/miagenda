import 'package:flutter/material.dart';
import 'package:frontend/components/forward_buttons.dart';
import '../api/arasaac_service.dart';
import '../api/student_config_service.dart';
import '../components/back_buttons.dart';
import '../components/custom_app_bar.dart';
import '../components/user_accesibility_info.dart';
import 'font_size.dart';

class ButtonSizePage extends StatefulWidget {
  final int? targetStudentId;
  final String? targetStudentName;

  const ButtonSizePage({
    super.key,
    this.targetStudentId,
    this.targetStudentName,
  });

  @override
  State<ButtonSizePage> createState() => _ButtonSizePageState();
}

class _ButtonSizePageState extends State<ButtonSizePage> {
  final ArasaacService _arasaacService = ArasaacService();
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final StudentConfigService _studentConfigService = StudentConfigService();

  bool _isLoadingStudentConfig = false;
  double _studentButtonScale = 1.0;

  ArasaacPictogram? _pictoTamano;
  ArasaacPictogram? _pictoBoton;

  bool get _isEditingManagedStudent => widget.targetStudentId != null;

  static const List _buttonOptions = [
  {'label': 'Pequeño', 'scale': 0.72, 'boxSize': 54.0, 'iconSize': 24.0},
  {'label': 'Mediano', 'scale': 1.0, 'boxSize': 78.0, 'iconSize': 44.0},
  {'label': 'Grande', 'scale': 1.38, 'boxSize': 108.0, 'iconSize': 72.0},
  ];

  @override
  void initState() {
    super.initState();
    if (_isEditingManagedStudent) {
      _loadManagedStudentConfig();
    } else {
      _accessibilityInfo.loadFromApi();
    }
    _loadPictograms();
  }

  double _sizeTokenToScale(dynamic raw) {
    switch (raw?.toString()) {
      case 'xs':
      case 's':
        return 0.72;
      case 'l':
      case 'xl':
        return 1.38;
      case 'm':
      default:
        return 1.0;
    }
  }

  String _scaleToSizeToken(double scale) {
    if (scale < 0.88) return 's';
    if (scale > 1.15) return 'l';
    return 'm';
  }

  Future<void> _loadManagedStudentConfig() async {
    setState(() => _isLoadingStudentConfig = true);
    final config = await _studentConfigService.getManagedStudentConfig(
      widget.targetStudentId!,
    );
    if (!mounted) return;
    setState(() {
      if (config != null) {
        _studentButtonScale = _sizeTokenToScale(config['buttonSize']);
      }
      _isLoadingStudentConfig = false;
    });
  }

  Future<void> _loadPictograms() async {
    try {
      final results = await Future.wait([
        _arasaacService.searchPictograms('tamaño'),
        _arasaacService.searchPictograms('botón'),
      ]);
      if (!mounted) return;
      setState(() {
        if (results[0].isNotEmpty) _pictoTamano = results[0].first;
        if (results[1].isNotEmpty) _pictoBoton = results[1].first;
      });
    } catch (_) {}
  }

  void _onSelectButtonScale(double scale) {
    if (_isEditingManagedStudent) {
      final double prev = _studentButtonScale;
      setState(() => _studentButtonScale = scale);
      _studentConfigService
          .updateManagedStudentConfig(
        widget.targetStudentId!,
        {'buttonSize': _scaleToSizeToken(scale)},
      )
          .then((ok) {
        if (!ok && mounted) {
          setState(() => _studentButtonScale = prev);
        }
      });
    } else {
      _accessibilityInfo.setButtonScaleAndSave(scale);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String appBarTitle = (_isEditingManagedStudent &&
        widget.targetStudentName != null &&
        widget.targetStudentName!.trim().isNotEmpty)
        ? 'Personalización de ${widget.targetStudentName!.trim()}'
        : 'Personalización';

    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color softPill = _accessibilityInfo.softPillColor;
        final Color primary = _accessibilityInfo.primaryColor;
        final Color cardBg = _accessibilityInfo.cardColor;
        final Color textCol = _accessibilityInfo.textColor;

        final double activeScale = _isEditingManagedStudent
            ? _studentButtonScale
            : _accessibilityInfo.buttonScale;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: SeluvisAppBar(title: appBarTitle),
          body: SafeArea(
            child: _isLoadingStudentConfig
                ? const Center(child: CircularProgressIndicator())
                : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            if (_pictoTamano != null)
                              Image.network(
                                _pictoTamano!.imageUrl,
                                width: 48,
                                height: 48,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.photo_size_select_small,
                                  size: 40,
                                  color: textCol,
                                ),
                              )
                            else
                              Icon(
                                Icons.photo_size_select_small,
                                size: 40,
                                color: textCol,
                              ),
                            const SizedBox(width: 8),
                            if (_pictoBoton != null)
                              Image.network(
                                _pictoBoton!.imageUrl,
                                width: 52,
                                height: 52,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => Icon(
                                  Icons.radio_button_checked,
                                  size: 42,
                                  color: textCol,
                                ),
                              )
                            else
                              Icon(
                                Icons.radio_button_checked,
                                size: 42,
                                color: textCol,
                              ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Cambiar tamaño\nde los botones',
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
                        Row(
                          mainAxisAlignment:
                          MainAxisAlignment.spaceEvenly,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: _buttonOptions.map((opt) {
                            final double scale = opt['scale'] as double;
                            final double boxSize =
                            opt['boxSize'] as double;
                            final double iconSize =
                            opt['iconSize'] as double;
                            final bool isSelected =
                                (activeScale - scale).abs() < 0.06;

                            return InkWell(
                              borderRadius: BorderRadius.circular(22),
                              onTap: () => _onSelectButtonScale(scale),
                              child: AnimatedContainer(
                                duration:
                                const Duration(milliseconds: 150),
                                width: boxSize,
                                height: boxSize,
                                decoration: BoxDecoration(
                                  color: softPill,
                                  borderRadius: BorderRadius.circular(22),
                                  border: isSelected
                                      ? Border.all(
                                    color: primary,
                                    width: 3.0,
                                  )
                                      : null,
                                ),
                                alignment: Alignment.center,
                                child: _pictoBoton != null
                                    ? Image.network(
                                  _pictoBoton!.imageUrl,
                                  width: iconSize,
                                  height: iconSize,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => Icon(
                                    Icons.radio_button_checked,
                                    size: iconSize * 0.85,
                                    color: textCol,
                                  ),
                                )
                                    : Icon(
                                  Icons.radio_button_checked,
                                  size: iconSize * 0.85,
                                  color: textCol,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 44),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          constraints: BoxConstraints(
                            minWidth: 105 * activeScale,
                            minHeight: 34 * activeScale,
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: 18 * activeScale,
                            vertical: 8 * activeScale,
                          ),
                          decoration: BoxDecoration(
                            color: softPill,
                            borderRadius:
                            BorderRadius.circular(18 * activeScale),
                          ),
                          child: Text(
                            'Boton',
                            style: TextStyle(
                              fontSize: 15 * activeScale,
                              fontWeight: FontWeight.w500,
                              color: textCol,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const StandardBackButton(),
                      StandardForwardButton(
                        destinationPage: FontSizePage(
                          targetStudentId: widget.targetStudentId,
                          targetStudentName: widget.targetStudentName,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: Container(
            color: cardBg,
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
}