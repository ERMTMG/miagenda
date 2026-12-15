import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../api/student_task_manager.dart';
import '../components/custom_app_bar.dart';
import '../components/sounds.dart';
import '../components/user_accesibility_info.dart';
import 'create_task_accesible.dart';
import 'task_emotion.dart';

class ViewCreatedStudentTaskPage extends StatefulWidget {
  final Map<String, dynamic> taskData;

  const ViewCreatedStudentTaskPage({
    super.key,
    this.taskData = const {
      'title': 'Dibujar',
      'timeRange': '9:30-10:00',
      'pictogramId': 2368,
    },
  });

  @override
  State<ViewCreatedStudentTaskPage> createState() =>
      _ViewCreatedStudentTaskPageState();
}

class _ViewCreatedStudentTaskPageState
    extends State<ViewCreatedStudentTaskPage> {
  final StudentTaskManager _taskManager = StudentTaskManager();
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();

  late bool _isCompleted;
  bool _isProcessing = false;
  bool _hasChanges = false;

  bool _confirmingDelete = false;
  Timer? _deleteConfirmTimer;

  late String _currentTitle;
  late String _currentTimeRange;
  Uint8List? _currentCustomBytes;
  String? _currentPictoUrl;

  @override
  void initState() {
    super.initState();
    final rawCompleted =
        widget.taskData['isCompleted'] ?? widget.taskData['completed'];
    _isCompleted = rawCompleted == true || rawCompleted == 1;
    _currentTitle = _resolveTitle();
    _currentTimeRange = _resolveTimeRange();
    _currentCustomBytes = _resolveCustomBytes();
    _currentPictoUrl = _resolvePictogramUrl();
  }

  @override
  void dispose() {
    _deleteConfirmTimer?.cancel();
    super.dispose();
  }

  bool get _isTaskActive {
    final dynamic rawBegin = widget.taskData['beginDateTime'];
    final dynamic rawEnd = widget.taskData['endDateTime'];

    final DateTime? begin = rawBegin is DateTime
        ? rawBegin
        : (rawBegin is String ? DateTime.tryParse(rawBegin)?.toLocal() : null);
    final DateTime? end = rawEnd is DateTime
        ? rawEnd
        : (rawEnd is String ? DateTime.tryParse(rawEnd)?.toLocal() : null);

    if (begin != null && end != null) {
      final now = DateTime.now();
      return !now.isBefore(begin) && !now.isAfter(end);
    }

    return widget.taskData['isInProgress'] == true;
  }

  Future<void> _openEditTask() async {
    if (_isProcessing) return;

    _deleteConfirmTimer?.cancel();
    if (_confirmingDelete) {
      setState(() => _confirmingDelete = false);
    }

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateTaskAccessiblePage(
          initialTaskData: {
            ...widget.taskData,
            'title': _currentTitle,
            'imageBinary': _currentCustomBytes,
            'imageUrl': _currentPictoUrl,
          },
        ),
      ),
    );

    if (!mounted) return;

    if (result is Map && result['updated'] == true) {
      setState(() {
        _hasChanges = true;
        if (result['title'] is String &&
            (result['title'] as String).trim().isNotEmpty) {
          _currentTitle = (result['title'] as String).trim();
        }
        if (result['imageChanged'] == true) {
          _currentCustomBytes = result['imageBinary'] as Uint8List?;
          _currentPictoUrl = result['imageUrl'] as String?;
        }
      });
    } else if (result == true) {
      _hasChanges = true;
      final int? taskId = _resolveTaskId();
      if (taskId != null && await _taskManager.getTaskDetails(taskId)) {
        final details = _taskManager.tareaActual;
        if (!mounted) return;
        setState(() {
          final updatedTitle =
          (details['title'] ?? details['name'] ?? '').toString().trim();
          if (updatedTitle.isNotEmpty) {
            _currentTitle = updatedTitle;
          }
          if (details['thumbnail'] != null) {
            _currentCustomBytes = _decodeBytes(details['thumbnail']);
          }
        });
      }
    }
  }

  int? _resolveTaskId() {
    final raw = widget.taskData['id'] ??
        widget.taskData['taskId'] ??
        widget.taskData['task_id'];
    if (raw == null) return null;
    return int.tryParse(raw.toString());
  }

  String _resolveTitle() {
    final raw = widget.taskData['title'] ??
        widget.taskData['name'] ??
        widget.taskData['taskName'];
    if (raw != null && raw.toString().trim().isNotEmpty) {
      return raw.toString().trim();
    }
    return 'Dibujar';
  }

  String _resolveTimeRange() {
    final direct = widget.taskData['timeRange'] ?? widget.taskData['schedule'];
    if (direct != null && direct.toString().trim().isNotEmpty) {
      return direct.toString().trim();
    }
    final start = widget.taskData['startTime']?.toString().trim();
    final end = widget.taskData['endTime']?.toString().trim();
    if (start != null && start.isNotEmpty && end != null && end.isNotEmpty) {
      return '$start-$end';
    }
    return '9:30-10:00';
  }

  String? _resolvePictogramUrl() {
    final directUrl = widget.taskData['pictogramUrl'] ??
        widget.taskData['imageUrl'] ??
        widget.taskData['pictoUrl'];
    if (directUrl != null && directUrl.toString().trim().isNotEmpty) {
      return directUrl.toString().trim();
    }
    final pictoId =
        widget.taskData['pictogramId'] ?? widget.taskData['arasaacId'];
    if (pictoId != null && pictoId.toString().trim().isNotEmpty) {
      return 'https://static.arasaac.org/pictograms/$pictoId/${pictoId}_300.png';
    }
    return null;
  }

  Uint8List? _decodeBytes(dynamic raw) {
    if (raw is Uint8List) return raw;
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final clean = (raw.contains(',') ? raw.split(',').last : raw).trim();
        return base64Decode(base64.normalize(clean));
      } catch (_) {
        return null;
      }
    }
    if (raw is Map && raw['data'] is List) {
      return Uint8List.fromList(List<int>.from(raw['data']));
    }
    return null;
  }

  Uint8List? _resolveCustomBytes() {
    return _decodeBytes(
      widget.taskData['imageBinary'] ?? widget.taskData['customImage'],
    );
  }

  Future<void> _toggleCompleteTask() async {
    if (_isProcessing) return;

    final messenger = ScaffoldMessenger.of(context);

    if (!_isTaskActive) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Solo puedes completar una tarea mientras está activa'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final int? taskId = _resolveTaskId();

    if (taskId == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No se ha encontrado el identificador de la tarea'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final bool targetCompleted = !_isCompleted;

    if (targetCompleted) {
      await Sounds.playTaskCompleted();
      if (!mounted) return;

      final emotionResult = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TaskFinishedEmotionPage(
          taskId: taskId,
          taskTitle: _currentTitle,
        ),
      ),
      );
      if (!mounted) return;

      if (emotionResult != null && emotionResult['completed'] == true) {
        setState(() {
          _isCompleted = true;
          _hasChanges = true;
        });
        Navigator.pop(context, true);
      }
      return;
    }

    setState(() => _isProcessing = true);

    final bool ok = await _taskManager.toggleTaskCompletion(
      taskId,
      completed: false,
    );
    if (!mounted) return;

    setState(() {
      _isProcessing = false;
      if (ok) {
        _isCompleted = false;
        _hasChanges = true;
      }
    });

    messenger.hideCurrentSnackBar();
    if (ok) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Tarea marcada como pendiente'),
          backgroundColor: Colors.orange,
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _taskManager.lastError ??
                'No se pudo actualizar el estado de la tarea',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _handleDeleteTap() async {
    if (_isProcessing) return;

    // Primera pulsación: armamos el botón durante 4 segundos
    if (!_confirmingDelete) {
      _deleteConfirmTimer?.cancel();
      setState(() => _confirmingDelete = true);
      _deleteConfirmTimer = Timer(const Duration(seconds: 4), () {
        if (mounted && _confirmingDelete) {
          setState(() => _confirmingDelete = false);
        }
      });
      return;
    }

    // Segunda pulsación: borramos directamente
    _deleteConfirmTimer?.cancel();

    final int? taskId = _resolveTaskId();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (taskId == null) {
      setState(() => _confirmingDelete = false);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('No se ha encontrado el identificador de la tarea'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isProcessing = true;
      _confirmingDelete = false;
    });

    final bool ok = await _taskManager.deleteTask(taskId);
    if (!mounted) return;

    setState(() => _isProcessing = false);

    messenger.hideCurrentSnackBar();
    if (ok) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Tarea eliminada correctamente'),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
      navigator.pop(true);
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _taskManager.lastError ?? 'No se pudo eliminar la tarea',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final String title = _currentTitle;
    final String timeRange = _currentTimeRange;
    final String? pictoUrl = _currentPictoUrl;
    final Uint8List? customBytes = _currentCustomBytes;

    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color textCol = _accessibilityInfo.textColor;
        final Color primary = _accessibilityInfo.primaryColor;
        final Color primaryFg =
        ThemeData.estimateBrightnessForColor(primary) == Brightness.dark
            ? Colors.white
            : Colors.black;
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.25);
        final double fScale = _accessibilityInfo.fontScale;

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !_isProcessing) {
              Navigator.pop(context, _hasChanges);
            }
          },
          child: Scaffold(
            backgroundColor: bgColor,
            appBar: const SeluvisAppBar(
              title: 'Vista de tarea',
              showProfileIcon: true,
            ),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: 22.0, vertical: 14.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. FILA SUPERIOR: Botón circular atrás + Título de la tarea
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _isProcessing
                              ? null
                              : () => Navigator.pop(context, _hasChanges),
                          child: Container(
                            width: 52 * btnScale,
                            height: 52 * btnScale,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: textCol,
                                width: 2.8,
                              ),
                            ),
                            child: Center(
                              child: Icon(
                                Icons.arrow_back_rounded,
                                size: 32 * btnScale,
                                color: textCol,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 40.0),
                            child: Text(
                              title,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 32 * fScale,
                                fontWeight: FontWeight.w400,
                                color: textCol,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 10),

                    // 2. PICTOGRAMA CENTRAL
                    Center(
                      child: SizedBox(
                        width: 145,
                        height: 130,
                        child: customBytes != null
                            ? Image.memory(customBytes, fit: BoxFit.contain)
                            : pictoUrl != null
                            ? Image.network(
                          pictoUrl,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.draw_outlined,
                            size: 96,
                            color: textCol,
                          ),
                        )
                            : Icon(
                          Icons.draw_outlined,
                          size: 96,
                          color: textCol,
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // 3. FRANJA HORARIA CON RELOJ
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.access_time_outlined,
                          size: 34,
                          color: textCol,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          timeRange,
                          style: TextStyle(
                            fontSize: 25 * fScale,
                            fontWeight: FontWeight.w400,
                            color: textCol,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 36),

                    // 4. BLOQUE CENTRAL DE ACCIONES (Completar, Modificar, Eliminar)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Botón 1: Marcar como completada / Tarea completada
                          Opacity(
                            opacity: _isTaskActive ? 1.0 : 0.45,
                            child: _buildActionPill(
                              label: _isCompleted
                                  ? 'Tarea completada'
                                  : 'Marcar como completada',
                              backgroundColor: _isCompleted
                                  ? const Color(0xFF4CAF50)
                                  : (_isTaskActive ? primary : Colors.grey),
                              textColor: (_isCompleted || !_isTaskActive)
                                  ? Colors.white
                                  : primaryFg,
                              height: 48 * btnScale,
                              fontSize: 21 * fScale,
                              leadingIcon: _isCompleted
                                  ? Icons.check_rounded
                                  : (_isTaskActive
                                  ? null
                                  : Icons.lock_clock_outlined),
                              isLoading: _isProcessing,
                              onTap: _isProcessing ? null : _toggleCompleteTask,
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Botón 2: Modificar tarea
                          _buildActionPill(
                            label: 'Modificar tarea',
                            backgroundColor: primary,
                            textColor: primaryFg,
                            height: 48 * btnScale,
                            fontSize: 21 * fScale,
                            leadingIcon: Icons.edit,
                            onTap: _isProcessing ? null : _openEditTask,
                          ),

                          const SizedBox(height: 16),

                          // Botón 3: Eliminar tarea (confirmación en 2 pulsaciones)
                          _buildActionPill(
                            label: _confirmingDelete
                                ? 'Pulsa otra vez para eliminar'
                                : 'Eliminar tarea',
                            backgroundColor: _confirmingDelete
                                ? const Color(0xFFD32F2F)
                                : primary,
                            textColor:
                            _confirmingDelete ? Colors.white : primaryFg,
                            height: 48 * btnScale,
                            fontSize: 21 * fScale,
                            leadingIcon: _confirmingDelete
                                ? Icons.delete_forever_rounded
                                : Icons.delete_outline,
                            onTap: _isProcessing ? null : _handleDeleteTap,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),

            // 5. PIE DE PÁGINA COPYRIGHT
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
          ),
        );
      },
    );
  }

  Widget _buildActionPill({
    required String label,
    required Color backgroundColor,
    required Color textColor,
    required double height,
    required double fontSize,
    IconData? leadingIcon,
    bool isLoading = false,
    required VoidCallback? onTap,
  }) {
    return SizedBox(
      height: height,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: textColor,
          disabledBackgroundColor: backgroundColor.withValues(alpha: 0.6),
          disabledForegroundColor: textColor.withValues(alpha: 0.8),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: isLoading
            ? SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2.8,
            color: textColor,
          ),
        )
            : Row(
          children: [
            if (leadingIcon != null)
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: textColor, width: 1.8),
                ),
                alignment: Alignment.center,
                child: Icon(
                  leadingIcon,
                  size: 20,
                  color: textColor,
                ),
              )
            else
              const SizedBox(width: 14),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w400,
                    color: textColor,
                  ),
                ),
              ),
            ),
            if (leadingIcon != null) const SizedBox(width: 24),
          ],
        ),
      ),
    );
  }
}