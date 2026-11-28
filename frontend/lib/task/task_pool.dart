import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../api/arasaac_service.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/user_accesibility_info.dart';
import 'alta_tarea.dart';

class TaskPoolPage extends StatefulWidget {
  final List? tasks;
  final String userRole;
  final ValueChanged? onSelectTask;
  final VoidCallback? onCreateTaskTap;

  const TaskPoolPage({
    super.key,
    this.tasks,
    this.userRole = 'student',
    this.onSelectTask,
    this.onCreateTaskTap,
  });

  @override
  State<TaskPoolPage> createState() => _TaskPoolPageState();
}

class _TaskPoolPageState extends State<TaskPoolPage> {
  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  final ArasaacService _arasaacService = ArasaacService();

  ArasaacPictogram? _defaultDrawPictogram;
  List _allTasks = [];
  int _currentPage = 1;
  static const int _itemsPerPage = 4;

  @override
  void initState() {
    super.initState();
    _initTasks();
    _loadDefaultPictogram();
  }

  void _initTasks() {
    if (widget.tasks != null && widget.tasks!.isNotEmpty) {
      _allTasks = List.from(widget.tasks!);
    } else {
      // Datos iniciales de ejemplo siguiendo el diseño de la interfaz
      _allTasks = [
        {
          'id': 1,
          'name': 'Dibujar',
          'timeRange': '9:30-10\n:00',
          'completedSteps': 3,
          'totalSteps': 3,
        },
      ];
    }
  }

  Future<void> _loadDefaultPictogram() async {
    try {
      final results = await _arasaacService.searchPictograms('dibujar');
      if (!mounted) return;
      if (results.isNotEmpty) {
        setState(() {
          _defaultDrawPictogram = results.first;
        });
      }
    } catch (_) {}
  }

  int get _totalPages {
    if (_allTasks.isEmpty) return 1;
    return (_allTasks.length / _itemsPerPage).ceil();
  }

  List get _currentPageTasks {
    if (_allTasks.isEmpty) return [];
    final int startIndex = (_currentPage - 1) * _itemsPerPage;
    if (startIndex >= _allTasks.length) return [];
    final int endIndex = (startIndex + _itemsPerPage).clamp(0, _allTasks.length);
    return _allTasks.sublist(startIndex, endIndex);
  }

  Uint8List? _decodeThumbnail(dynamic task) {
    if (task is! Map) return null;
    final dynamic raw = task['thumbnail'] ?? task['imageBytes'];
    if (raw == null) return null;
    if (raw is Uint8List) return raw;
    if (raw is String && raw.isNotEmpty) {
      try {
        final String clean = (raw.contains(',') ? raw.split(',').last : raw)
            .replaceAll(RegExp(r'\s+'), '');
        return base64Decode(base64.normalize(clean));
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  String _resolveTimeRange(dynamic task) {
    if (task is! Map) return '';
    if (task['timeRange'] != null && task['timeRange'].toString().isNotEmpty) {
      return task['timeRange'].toString();
    }
    final String? beginRaw = task['beginTime']?.toString();
    final String? durationRaw = task['duration']?.toString();
    if (beginRaw != null && beginRaw.isNotEmpty) {
      try {
        final DateTime start = DateTime.parse(beginRaw).toLocal();
        final String startStr =
            '${start.hour}:${start.minute.toString().padLeft(2, '0')}';

        if (durationRaw != null && durationRaw.contains(':')) {
          final parts = durationRaw.split(':');
          final int addH = int.tryParse(parts[0]) ?? 0;
          final int addM = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
          final DateTime end = start.add(Duration(hours: addH, minutes: addM));
          final String endStr =
              '${end.hour}:${end.minute.toString().padLeft(2, '0')}';
          return '$startStr-$endStr';
        }
        return startStr;
      } catch (_) {}
    }
    return '9:30-10\n:00';
  }

  String _resolveStepsText(dynamic task) {
    if (task is! Map) return '0/0\npasos';
    final int total = (task['totalSteps'] as num?)?.toInt() ??
        (task['steps'] is List ? (task['steps'] as List).length : 3);
    final int done = (task['completedSteps'] as num?)?.toInt() ?? total;
    return '$done/$total\npasos';
  }

  void _handleSelectTask(dynamic task) {
    HapticFeedback.lightImpact();
    if (widget.onSelectTask != null) {
      widget.onSelectTask!(task);
      return;
    }
    Navigator.pop(context, task);
  }

  Future<void> _handleCreateNewTask() async {
    HapticFeedback.selectionClick();
    if (widget.onCreateTaskTap != null) {
      widget.onCreateTaskTap!();
      return;
    }

    final dynamic result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddTaskPage(userRole: widget.userRole),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        if (result is Map) {
          _allTasks.add(result);
          _currentPage = _totalPages;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool canGoPrev = _currentPage > 1;
    final bool canGoNext = _currentPage < _totalPages;
    final List visibleTasks = _currentPageTasks;

    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = _accessibilityInfo.backgroundColor;
        final Color primary = _accessibilityInfo.primaryColor;
        final Color softPill = _accessibilityInfo.softPillColor;
        final Color cardBg = _accessibilityInfo.cardColor;
        final Color textCol = _accessibilityInfo.textColor;
        final Color taskTileBg = _accessibilityInfo.isDarkMode
            ? const Color(0xFF3A353D)
            : const Color(0xFFEAE5E3);
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.2);

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Elegir tarea',
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14.0, 14.0, 14.0, 14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. CONTENEDOR PRINCIPAL MALVA SUAVE
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                      decoration: BoxDecoration(
                        color: softPill,
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Column(
                        children: [
                          // Lista de tarjetas de tareas
                          Expanded(
                            child: visibleTasks.isEmpty
                                ? Center(
                              child: Text(
                                'No hay tareas disponibles',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: textCol,
                                ),
                              ),
                            )
                                : ListView.separated(
                              itemCount: visibleTasks.length,
                              separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final dynamic task = visibleTasks[index];
                                return _buildTaskCard(
                                  task: task,
                                  tileColor: taskTileBg,
                                  textColor: textCol,
                                  btnScale: btnScale,
                                );
                              },
                            ),
                          ),

                          const SizedBox(height: 12),

                          // 2. BARRA DE PAGINACIÓN: [ (<<)   Pág 1 de 2   (>>) ]
                          Padding(
                            padding:
                            const EdgeInsets.symmetric(horizontal: 20.0),
                            child: Container(
                              constraints:
                              BoxConstraints(minHeight: 38 * btnScale),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: taskTileBg,
                                borderRadius: BorderRadius.circular(22),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: canGoPrev
                                        ? () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _currentPage--);
                                    }
                                        : null,
                                    child: Container(
                                      width: 44,
                                      height: 26,
                                      decoration: BoxDecoration(
                                        color: softPill,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        Icons.keyboard_double_arrow_left,
                                        size: 20,
                                        color: canGoPrev
                                            ? Colors.black
                                            : Colors.black38,
                                      ),
                                    ),
                                  ),
                                  Flexible(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8.0),
                                      child: Text(
                                        'Pág $_currentPage de $_totalPages',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w400,
                                          color: textCol,
                                        ),
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: canGoNext
                                        ? () {
                                      HapticFeedback.selectionClick();
                                      setState(() => _currentPage++);
                                    }
                                        : null,
                                    child: Container(
                                      width: 44,
                                      height: 26,
                                      decoration: BoxDecoration(
                                        color: softPill,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        Icons.keyboard_double_arrow_right,
                                        size: 20,
                                        color: canGoNext
                                            ? Colors.black
                                            : Colors.black38,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 3. FILA INFERIOR: Botón Volver + "(+) Crear tarea nueva"
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const StandardBackButton(),
                      const SizedBox(width: 12),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: _handleCreateNewTask,
                          child: Container(
                            constraints:
                            BoxConstraints(minHeight: 48 * btnScale),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: primary,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 26,
                                  height: 26,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Icon(
                                    Icons.add,
                                    size: 20,
                                    color: primary,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Flexible(
                                  child: Text(
                                    'Crear tarea nueva',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w400,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // 4. PIE DE PÁGINA COPYRIGHT
          bottomNavigationBar: Container(
            color: cardBg,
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

  Widget _buildTaskCard({
    required dynamic task,
    required Color tileColor,
    required Color textColor,
    required double btnScale,
  }) {
    final String taskName =
        (task is Map ? task['name']?.toString() : null) ?? 'Tarea';
    final String timeRange = _resolveTimeRange(task);
    final String stepsText = _resolveStepsText(task);
    final Uint8List? thumbBytes = _decodeThumbnail(task);
    final String? imageUrl = (task is Map ? task['imageUrl']?.toString() : null) ??
        _defaultDrawPictogram?.imageUrl;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: tileColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Columna izquierda: Horario + icono reloj
          SizedBox(
            width: 56,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  timeRange,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.15,
                    fontWeight: FontWeight.w400,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 6),
                Icon(
                  Icons.access_time,
                  size: 32,
                  color: textColor,
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Imagen / Pictograma cuadrado redondeado
          Container(
            width: 78,
            height: 78,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: thumbBytes != null
                ? ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.memory(
                thumbBytes,
                fit: BoxFit.contain,
              ),
            )
                : imageUrl != null
                ? ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.edit_outlined,
                  size: 42,
                  color: Colors.black87,
                ),
              ),
            )
                : const Icon(
              Icons.edit_outlined,
              size: 42,
              color: Colors.black87,
            ),
          ),

          const SizedBox(width: 10),

          // Título de la tarea + contador "3/3 pasos"
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  taskName,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w400,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  stepsText,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.15,
                    fontWeight: FontWeight.w400,
                    color: textColor,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Botón circular derecho con "+" en trazo grueso
          InkWell(
            customBorder: const CircleBorder(),
            onTap: () => _handleSelectTask(task),
            child: Container(
              width: 50 * btnScale,
              height: 50 * btnScale,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: textColor,
                  width: 3.0,
                ),
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.add_rounded,
                size: 34,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}