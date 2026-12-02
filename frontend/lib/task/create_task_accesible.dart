import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../api/arasaac_service.dart';
import '../api/student_task_manager.dart';
import '../components/custom_app_bar.dart';
import '../components/user_accesibility_info.dart';
import 'select_pictogram.dart';
import 'fav_pictograms.dart';
import 'recent_pictograms.dart';
import 'set_start_date.dart';
import 'set_duration.dart';

class CreateTaskAccessiblePage extends StatefulWidget {
  final ValueChanged? onTaskSaved;
  final Map<String, dynamic>? initialTaskData;

  const CreateTaskAccessiblePage({
    super.key,
    this.onTaskSaved,
    this.initialTaskData,
  });

  @override
  State<CreateTaskAccessiblePage> createState() =>
      _CreateTaskAccessiblePageState();
}

class _CreateTaskAccessiblePageState extends State<CreateTaskAccessiblePage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final ArasaacService _arasaacService = ArasaacService();
  final TextEditingController _nameController = TextEditingController();

  DateTime? _startDateTime;
  TimeOfDay? _durationTime;

  String? _namePictoUrl;
  String? _datePictoUrl;
  String? _durationPictoUrl;

  ArasaacPictogram? _mainPictogram;
  Uint8List? _mainCustomImageBytes;
  String? _initialImageUrl;
  bool _imageChanged = false;

  bool _isSaving = false;

  bool get _isEditMode => widget.initialTaskData != null;

  bool get _hasSelectedMedia =>
      _mainPictogram != null ||
          (_mainCustomImageBytes != null && _mainCustomImageBytes!.isNotEmpty) ||
          (_initialImageUrl != null && _initialImageUrl!.isNotEmpty);

  bool get _isReadyToSave {
    if (_nameController.text.trim().isEmpty) return false;
    if (_isEditMode) return true;
    return _startDateTime != null &&
        _durationTime != null &&
        (_durationTime!.hour > 0 || _durationTime!.minute > 0);
  }

  @override
  void initState() {
    super.initState();
    _initFromExistingTask();
    _nameController.addListener(_onFormChanged);
    _loadFieldPictograms();
  }

  void _initFromExistingTask() {
    final data = widget.initialTaskData;
    if (data == null) return;

    final rawTitle = data['title'] ?? data['name'] ?? data['taskName'];
    if (rawTitle != null) {
      _nameController.text = rawTitle.toString().trim();
    }

    final rawBytes =
        data['imageBinary'] ?? data['customImage'] ?? data['thumbnail'];
    if (rawBytes is Uint8List && rawBytes.isNotEmpty) {
      _mainCustomImageBytes = rawBytes;
    } else if (rawBytes is String && rawBytes.trim().isNotEmpty) {
      try {
        final clean =
        (rawBytes.contains(',') ? rawBytes.split(',').last : rawBytes)
            .trim();
        _mainCustomImageBytes = base64Decode(base64.normalize(clean));
      } catch (_) {}
    }

    if (_mainCustomImageBytes == null) {
      final rawUrl =
          data['imageUrl'] ?? data['pictogramUrl'] ?? data['pictoUrl'];
      if (rawUrl != null && rawUrl.toString().trim().isNotEmpty) {
        _initialImageUrl = rawUrl.toString().trim();
      } else {
        final pictoId = data['pictogramId'] ?? data['arasaacId'];
        if (pictoId != null && pictoId.toString().trim().isNotEmpty) {
          _initialImageUrl =
          'https://static.arasaac.org/pictograms/$pictoId/${pictoId}_300.png';
        }
      }
    }
  }

  Future<void> _loadFieldPictograms() async {
    try {
      final results = await Future.wait([
        _arasaacService.searchPictograms('ficha'),
        _arasaacService.searchPictograms('calendario'),
        _arasaacService.searchPictograms('duración'),
      ]);

      if (!mounted) return;
      setState(() {
        if (results[0].isNotEmpty) {
          _namePictoUrl = results[0].first.imageUrl;
        }
        if (results[1].isNotEmpty) {
          _datePictoUrl = results[1].first.imageUrl;
        }
        if (results[2].isNotEmpty) {
          _durationPictoUrl = results[2].first.imageUrl;
        }
      });
    } catch (_) {
      // Sin conexión o sin pictogramas disponibles
    }
  }

  int? _resolveEditTaskId() {
    final data = widget.initialTaskData;
    if (data == null) return null;
    final raw = data['id'] ?? data['taskId'] ?? data['task_id'];
    if (raw == null) return null;
    return int.tryParse(raw.toString());
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController.removeListener(_onFormChanged);
    _nameController.dispose();
    super.dispose();
  }

  void _aplicarPictograma(dynamic resultado) {
    if (resultado == null || !mounted) return;
    HapticFeedback.lightImpact();

    setState(() {
      if (resultado is ArasaacPictogram) {
        _mainPictogram = resultado;
        _mainCustomImageBytes = null;
        _initialImageUrl = null;
        _imageChanged = true;
      } else if (resultado is Uint8List) {
        _mainCustomImageBytes = resultado;
        _mainPictogram = null;
        _initialImageUrl = null;
        _imageChanged = true;
      }
    });
  }

  Future<void> _navegarAPictogramas(Widget destino) async {
    if (_isSaving) return;
    HapticFeedback.selectionClick();
    final resultado = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => destino),
    );
    _aplicarPictograma(resultado);
  }

  Future<void> _selectStartDateTime() async {
    if (_isSaving) return;
    HapticFeedback.selectionClick();
    final dynamic result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SetStartDatePage(
          initialDateTime: _startDateTime ?? DateTime.now(),
        ),
      ),
    );

    if (result is DateTime && mounted) {
      HapticFeedback.lightImpact();
      setState(() {
        _startDateTime = result;
      });
    }
  }

  Future<void> _selectDuration() async {
    if (_isSaving) return;
    HapticFeedback.selectionClick();
    final Duration initialDuration = _durationTime != null
        ? Duration(hours: _durationTime!.hour, minutes: _durationTime!.minute)
        : const Duration(hours: 1, minutes: 0);

    final dynamic result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SetDurationPage(
          initialDuration: initialDuration,
        ),
      ),
    );

    if (result is Duration && mounted) {
      HapticFeedback.lightImpact();
      setState(() {
        _durationTime = TimeOfDay(
          hour: result.inHours.clamp(0, 23),
          minute: (result.inMinutes % 60).clamp(0, 59),
        );
      });
    }
  }

  String _formatDateTime(DateTime dt) {
    final String day = dt.day.toString().padLeft(2, '0');
    final String month = dt.month.toString().padLeft(2, '0');
    final String hour = dt.hour.toString().padLeft(2, '0');
    final String minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/${dt.year}  $hour:$minute';
  }

  String _formatDurationLabel(TimeOfDay duration) {
    final String hh = duration.hour.toString().padLeft(2, '0');
    final String mm = duration.minute.toString().padLeft(2, '0');
    return '${hh}h ${mm}m';
  }

  String _formatDurationSql(TimeOfDay duration) {
    final String hh = duration.hour.toString().padLeft(2, '0');
    final String mm = duration.minute.toString().padLeft(2, '0');
    return '$hh:$mm:00';
  }

  Future<String?> _encodeMediaToBase64(
      Uint8List? customBytes,
      ArasaacPictogram? pictogram,
      ) async {
    if (customBytes != null && customBytes.isNotEmpty) {
      return base64Encode(customBytes);
    }
    if (pictogram != null) {
      try {
        final response = await http.get(Uri.parse(pictogram.imageUrl));
        if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
          return base64Encode(response.bodyBytes);
        }
      } catch (e) {
        print('Error descargando pictograma para Base64: $e');
      }
    }
    return null;
  }

  Future<void> _saveAccessibleTask() async {
    if (_isSaving) return;
    HapticFeedback.mediumImpact();

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final String taskName = _nameController.text.trim();

    if (taskName.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Escribe el nombre de la tarea antes de guardar'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_isEditMode) {
      await _updateExistingTask(taskName, messenger, navigator);
      return;
    }

    if (_startDateTime == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Selecciona la fecha y hora de inicio'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final int totalMinutes = _durationTime != null
        ? (_durationTime!.hour * 60 + _durationTime!.minute)
        : 0;

    if (totalMinutes <= 0) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Selecciona una duración mayor a 0 minutos'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final String? thumbnailBase64 =
      await _encodeMediaToBase64(_mainCustomImageBytes, _mainPictogram);

      final Map<String, dynamic> payload = {
        'title': taskName,
        'thumbnail': thumbnailBase64,
        'beginDateTime': _startDateTime!.toUtc().toIso8601String(),
        'duration': _formatDurationSql(_durationTime!),
      };

      final manager = StudentTaskManager();
      final int? createdTaskId = await manager.createTask(payload);

      if (!mounted) return;
      setState(() => _isSaving = false);

      if (createdTaskId == null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(manager.lastError ?? 'Error al crear la tarea'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      messenger.showSnackBar(
        SnackBar(
          content: Text('Tarea "$taskName" guardada correctamente'),
          backgroundColor: Colors.green,
        ),
      );

      if (widget.onTaskSaved != null) {
        widget.onTaskSaved!(createdTaskId);
      }
      navigator.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Error inesperado: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _updateExistingTask(
      String taskName,
      ScaffoldMessengerState messenger,
      NavigatorState navigator,
      ) async {
    final int? taskId = _resolveEditTaskId();
    if (taskId == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No se encontró el identificador de la tarea'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final Map<String, dynamic> changes = {
        'title': taskName,
      };

      Uint8List? updatedBytes = _mainCustomImageBytes;
      if (_imageChanged) {
        final String? thumbnailBase64 =
        await _encodeMediaToBase64(_mainCustomImageBytes, _mainPictogram);
        changes['thumbnail'] = thumbnailBase64;
        updatedBytes =
        thumbnailBase64 != null ? base64Decode(thumbnailBase64) : null;
      }

      final manager = StudentTaskManager();
      final bool ok = await manager.updateTask(taskId, changes);

      if (!mounted) return;
      setState(() => _isSaving = false);

      if (!ok) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(manager.lastError ?? 'Error al modificar la tarea'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      messenger.showSnackBar(
        SnackBar(
          content: Text('Tarea "$taskName" modificada correctamente'),
          backgroundColor: Colors.green,
        ),
      );

      navigator.pop({
        'updated': true,
        'title': taskName,
        'imageChanged': _imageChanged,
        'imageBinary': updatedBytes,
        'imageUrl': _imageChanged ? null : _initialImageUrl,
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Error inesperado: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildFieldLabel({
    required String label,
    required String? imageUrl,
    required IconData fallbackIcon,
    required Color textCol,
  }) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
      child: Row(
        children: [
          SizedBox(
            width: 38,
            height: 38,
            child: (imageUrl != null && imageUrl.isNotEmpty)
                ? Image.network(
              imageUrl,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Icon(
                fallbackIcon,
                size: 28,
                color: textCol,
              ),
            )
                : Icon(
              fallbackIcon,
              size: 28,
              color: textCol,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w400,
                color: textCol,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCircularBackButton(Color bgColor, Color textCol) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: _isSaving
          ? null
          : () {
        HapticFeedback.selectionClick();
        Navigator.of(context).pop();
      },
      child: Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: bgColor,
          border: Border.all(
            color: textCol,
            width: 3.5,
          ),
        ),
        alignment: Alignment.center,
        child: Transform.scale(
          scaleX: -1,
          child: Icon(
            Icons.refresh_rounded,
            size: 38,
            color: textCol,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color textCol = _accessibilityInfo.textColor;
        final Color activeAccent = _accessibilityInfo.primaryColor;
        final Color boxColor = _accessibilityInfo.isDarkMode
            ? _accessibilityInfo.cardColor
            : const Color(0xFFDADADA);
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.25);

        final bool hasStartDate = _startDateTime != null;
        final bool hasDuration = _durationTime != null;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: SeluvisAppBar(
            title: _isEditMode ? 'Modificar tarea' : 'Crear nueva tarea',
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. NOMBRE DE LA TAREA
                        _buildFieldLabel(
                          label: 'Nombre',
                          imageUrl: _namePictoUrl,
                          fallbackIcon: Icons.badge_outlined,
                          textCol: textCol,
                        ),
                        Container(
                          height: 54 * btnScale.clamp(0.9, 1.15),
                          decoration: BoxDecoration(
                            color: boxColor,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          alignment: Alignment.center,
                          child: TextField(
                            controller: _nameController,
                            enabled: !_isSaving,
                            maxLength: 255,
                            style: TextStyle(
                              fontSize: 18,
                              color: textCol,
                            ),
                            decoration: const InputDecoration(
                              counterText: '',
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),

                        // 2 y 3. FECHA Y DURACIÓN (solo al crear; PUT /api/student/tasks/:id solo edita título e imagen)
                        if (!_isEditMode) ...[
                          const SizedBox(height: 24),
                          _buildFieldLabel(
                            label: 'Fecha y hora de inicio',
                            imageUrl: _datePictoUrl,
                            fallbackIcon: Icons.calendar_today_outlined,
                            textCol: textCol,
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: _isSaving ? null : _selectStartDateTime,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              constraints: BoxConstraints(
                                minHeight: 58 * btnScale.clamp(0.9, 1.15),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: hasStartDate
                                    ? activeAccent.withValues(alpha: 0.18)
                                    : boxColor,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: hasStartDate
                                      ? activeAccent
                                      : Colors.transparent,
                                  width: 2.2,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      hasStartDate
                                          ? _formatDateTime(_startDateTime!)
                                          : 'Pulsar para elegir fecha y hora',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: hasStartDate
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: textCol,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    hasStartDate
                                        ? Icons.check_circle_rounded
                                        : Icons.arrow_forward_ios_rounded,
                                    size: 22,
                                    color:
                                    hasStartDate ? activeAccent : textCol,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          _buildFieldLabel(
                            label: 'Duración',
                            imageUrl: _durationPictoUrl,
                            fallbackIcon: Icons.timer_outlined,
                            textCol: textCol,
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: _isSaving ? null : _selectDuration,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              constraints: BoxConstraints(
                                minHeight: 58 * btnScale.clamp(0.9, 1.15),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: hasDuration
                                    ? activeAccent.withValues(alpha: 0.18)
                                    : boxColor,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: hasDuration
                                      ? activeAccent
                                      : Colors.transparent,
                                  width: 2.2,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      hasDuration
                                          ? _formatDurationLabel(_durationTime!)
                                          : 'Pulsar para elegir duración',
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: hasDuration
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: textCol,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    hasDuration
                                        ? Icons.check_circle_rounded
                                        : Icons.arrow_forward_ios_rounded,
                                    size: 22,
                                    color:
                                    hasDuration ? activeAccent : textCol,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 28),

                        // 4. PICTOGRAMA PRINCIPAL
                        Padding(
                          padding:
                          const EdgeInsets.only(left: 6.0, bottom: 12.0),
                          child: Text(
                            _isEditMode
                                ? 'Cambiar pictograma'
                                : 'Añadir pictograma',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w400,
                              color: textCol,
                            ),
                          ),
                        ),
                        _buildAccessiblePictogramPicker(
                          pictogram: _mainPictogram,
                          customImageBytes: _mainCustomImageBytes,
                          fallbackImageUrl: _initialImageUrl,
                          boxColor: boxColor,
                          textCol: textCol,
                          btnScale: btnScale,
                          size: 140,
                          onSelectTap: () =>
                              _navegarAPictogramas(const SelectPictogramPage()),
                          onFavTap: () =>
                              _navegarAPictogramas(const FavPictogramsPage()),
                          onRecentTap: () => _navegarAPictogramas(
                              const RecentPictogramsPage()),
                          onClearTap: (!_isSaving && _hasSelectedMedia)
                              ? () {
                            HapticFeedback.selectionClick();
                            setState(() {
                              _mainPictogram = null;
                              _mainCustomImageBytes = null;
                              _initialImageUrl = null;
                              _imageChanged = true;
                            });
                          }
                              : null,
                        ),

                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),

                // 5. BARRA INFERIOR FIJA: Volver + Guardar (tick)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 6, 24, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildCircularBackButton(bgColor, textCol),
                      InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _isSaving ? null : _saveAccessibleTask,
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isReadyToSave
                                ? const Color(0xFF4CAF50)
                                : bgColor,
                            border: Border.all(
                              color: _isReadyToSave
                                  ? const Color(0xFF2E7D32)
                                  : textCol,
                              width: 3.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: _isSaving
                              ? const SizedBox(
                            width: 26,
                            height: 26,
                            child: CircularProgressIndicator(
                              strokeWidth: 3.0,
                              color: Colors.white,
                            ),
                          )
                              : Icon(
                            Icons.check_rounded,
                            size: 36,
                            color:
                            _isReadyToSave ? Colors.white : textCol,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 6. PIE DE PÁGINA COPYRIGHT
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

  Widget _buildAccessiblePictogramPicker({
    required ArasaacPictogram? pictogram,
    required Uint8List? customImageBytes,
    String? fallbackImageUrl,
    required Color boxColor,
    required Color textCol,
    required double btnScale,
    required double size,
    required VoidCallback onSelectTap,
    required VoidCallback onFavTap,
    required VoidCallback onRecentTap,
    VoidCallback? onClearTap,
  }) {
    final double boxDim = size * btnScale.clamp(0.9, 1.12);
    final double sideBtnDim = (size * 0.44) * btnScale.clamp(0.9, 1.12);

    Widget preview;
    if (customImageBytes != null && customImageBytes.isNotEmpty) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(
          customImageBytes,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) =>
              _buildAddImagePlaceholder(boxDim * 0.65),
        ),
      );
    } else if (pictogram != null) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          pictogram.imageUrl,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) =>
              _buildAddImagePlaceholder(boxDim * 0.65),
        ),
      );
    } else if (fallbackImageUrl != null && fallbackImageUrl.isNotEmpty) {
      preview = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.network(
          fallbackImageUrl,
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) =>
              _buildAddImagePlaceholder(boxDim * 0.65),
        ),
      );
    } else {
      preview = _buildAddImagePlaceholder(boxDim * 0.65);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onSelectTap,
              child: Container(
                width: boxDim,
                height: boxDim,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: boxColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: preview,
              ),
            ),
            if (onClearTap != null)
              Positioned(
                top: -6,
                right: -6,
                child: InkWell(
                  onTap: onClearTap,
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: const BoxDecoration(
                      color: Colors.redAccent,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 18),
        Column(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onFavTap,
              child: Container(
                width: sideBtnDim,
                height: sideBtnDim,
                decoration: BoxDecoration(
                  color: boxColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.star_border_rounded,
                  size: sideBtnDim * 0.72,
                  color: textCol,
                ),
              ),
            ),
            SizedBox(height: sideBtnDim * 0.24),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onRecentTap,
              child: Container(
                width: sideBtnDim,
                height: sideBtnDim,
                decoration: BoxDecoration(
                  color: boxColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.history_rounded,
                  size: sideBtnDim * 0.66,
                  color: textCol,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAddImagePlaceholder(double iconSize) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: iconSize,
          height: iconSize * 0.9,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF29B6F6),
                Color(0xFF0288D1),
              ],
            ),
          ),
          child: Icon(
            Icons.landscape_rounded,
            size: iconSize * 0.68,
            color: const Color(0xFF01579B),
          ),
        ),
        Positioned(
          right: 2,
          bottom: 2,
          child: Container(
            width: iconSize * 0.42,
            height: iconSize * 0.42,
            decoration: const BoxDecoration(
              color: Color(0xFF2E7D32),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.add_rounded,
              size: iconSize * 0.32,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}