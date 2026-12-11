import 'package:flutter/material.dart';
import 'package:frontend/components/forward_buttons.dart';
import '../api/arasaac_service.dart';
import '../api/student_config_service.dart';
import '../components/back_buttons.dart';
import '../components/custom_app_bar.dart';
import '../components/user_accesibility_info.dart';
import 'color_theme.dart';

class FontSizePage extends StatefulWidget {
  final int? targetStudentId;
  final String? targetStudentName;

  const FontSizePage({
    super.key,
    this.targetStudentId,
    this.targetStudentName,
  });

  @override
  State<FontSizePage> createState() => _FontSizePageState();
}

class _FontSizePageState extends State<FontSizePage> {
  final ArasaacService _arasaacService = ArasaacService();
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final StudentConfigService _studentConfigService = StudentConfigService();

  bool _isLoadingStudentConfig = false;
  double _studentFontScale = 1.0;

  ArasaacPictogram? _pictoTamano;

  bool get _isEditingManagedStudent => widget.targetStudentId != null;

  static const List _fontOptions = [
  {'scale': 0.72, 'boxSize': 54.0, 'glyphSize': 24.0},
  {'scale': 1.0, 'boxSize': 78.0, 'glyphSize': 44.0},
  {'scale': 1.42, 'boxSize': 110.0, 'glyphSize': 74.0},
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
        return 1.42;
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
        _studentFontScale = _sizeTokenToScale(config['fontSize']);
      }
      _isLoadingStudentConfig = false;
    });
  }

  Future<void> _loadPictograms() async {
    try {
      final results = await _arasaacService.searchPictograms('tamaño');
      if (!mounted) return;
      if (results.isNotEmpty) {
        setState(() => _pictoTamano = results.first);
      }
    } catch (_) {}
  }

  void _onSelectFontScale(double scale) {
    if (_isEditingManagedStudent) {
      final double prev = _studentFontScale;
      setState(() => _studentFontScale = scale);
      _studentConfigService
          .updateManagedStudentConfig(
        widget.targetStudentId!,
        {'fontSize': _scaleToSizeToken(scale)},
      )
          .then((ok) {
        if (!ok && mounted) {
          setState(() => _studentFontScale = prev);
        }
      });
    } else {
      _accessibilityInfo.setFontScaleAndSave(scale);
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
            ? _studentFontScale
            : _accessibilityInfo.fontScale;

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
                            Text(
                              'ú',
                              style: TextStyle(
                                fontSize: 44,
                                fontWeight: FontWeight.w600,
                                color: textCol,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Cambiar tamaño\nde las letras',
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
                          children: _fontOptions.map((opt) {
                            final double scale = opt['scale'] as double;
                            final double boxSize =
                            opt['boxSize'] as double;
                            final double glyphSize =
                            opt['glyphSize'] as double;
                            final bool isSelected =
                                (activeScale - scale).abs() < 0.06;

                            return InkWell(
                              borderRadius: BorderRadius.circular(22),
                              onTap: () => _onSelectFontScale(scale),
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
                                child: Text(
                                  'ú',
                                  style: TextStyle(
                                    fontSize: glyphSize,
                                    fontWeight: FontWeight.w600,
                                    color: textCol,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 44),
                        Text(
                          'Texto de ejemplo',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18 * activeScale,
                            fontWeight: FontWeight.w400,
                            color: textCol,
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
                        destinationPage: ColorThemePage(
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