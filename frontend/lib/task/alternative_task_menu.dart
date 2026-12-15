import 'package:flutter/material.dart';
import '../components/back_buttons.dart';
import '../components/custom_app_bar.dart';
import '../components/user_accesibility_info.dart';
import 'alternative_task_item.dart';
import 'dart:convert';
import 'dart:typed_data';

export 'alternative_task_item.dart';

class AlternativeTaskSelectionPage extends StatefulWidget {
  final List<AlternativeTaskItem>? tasks;
  final int? studentId;
  final String? studentName;
  final ValueChanged<AlternativeTaskItem>? onTaskSelected;

  const AlternativeTaskSelectionPage({
    super.key,
    this.tasks,
    this.studentId,
    this.studentName,
    this.onTaskSelected,
  });

  @override
  State<AlternativeTaskSelectionPage> createState() =>
      _AlternativeTaskSelectionPageState();
}

class _AlternativeTaskSelectionPageState
    extends State<AlternativeTaskSelectionPage> {
  static const Color _lightCardFill = Color(0xFFA96E8B);

  final UserAccessibilityInfo _accessibilityInfo = UserAccessibilityInfo();
  late final AlternativeTaskController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AlternativeTaskController(initialTasks: widget.tasks);
    _controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant AlternativeTaskSelectionPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tasks != oldWidget.tasks) {
      _controller.setTasks(widget.tasks, notify: true);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _accessibilityInfo,
      builder: (context, _) {
        final bool isDark = _accessibilityInfo.isDarkMode;
        final Color bgColor =
        isDark ? _accessibilityInfo.backgroundColor : Colors.white;
        final Color textCol = _accessibilityInfo.textColor;
        final Color panelBg =
        isDark ? _accessibilityInfo.cardColor : const Color(0xFFD9D9D9);
        final Color headerPillBg = isDark
            ? Color.alphaBlend(
          _accessibilityInfo.primaryColor.withValues(alpha: 0.24),
          _accessibilityInfo.cardColor,
        )
            : const Color(0xFFD3C5CE);
        final Color taskCardColor = isDark
            ? Color.alphaBlend(
          _accessibilityInfo.primaryColor.withValues(alpha: 0.42),
          _accessibilityInfo.cardColor,
        )
            : _lightCardFill;
        final Color arrowButtonBg =
        isDark ? bgColor : const Color(0xFFD9D9D9);
        final double btnScale = _accessibilityInfo.buttonScale.clamp(0.85, 1.25);
        final double fScale = _accessibilityInfo.fontScale;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Tareas alternativas',
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const StandardBackButton(),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 14, right: 12),
                          child: Text(
                            'Elige otra tarea\npara realizar',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 28 * fScale,
                              height: 1.18,
                              fontWeight: FontWeight.w400,
                              color: textCol,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                    decoration: BoxDecoration(
                      color: panelBg,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: headerPillBg,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Tareas alternativas',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 22 * fScale,
                              fontWeight: FontWeight.w400,
                              color: textCol,
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        ...List.generate(AlternativeTaskController.tasksPerPage,
                                (slotIndex) {
                              final AlternativeTaskItem? task =
                              _controller.taskAtSlot(slotIndex);

                              return Padding(
                                padding: EdgeInsets.only(
                                  bottom: slotIndex == 0 ? 18 : 0,
                                ),
                                child: task != null
                                    ? _buildTaskCard(
                                  task: task,
                                  cardColor: taskCardColor,
                                  btnScale: btnScale,
                                  fScale: fScale,
                                  onTap: () => _controller.selectTask(
                                    context,
                                    task,
                                    onTaskSelected: widget.onTaskSelected,
                                  ),
                                )
                                    : _buildEmptySlotCard(
                                  cardColor: taskCardColor,
                                  btnScale: btnScale,
                                ),
                              );
                            }),
                        const SizedBox(height: 22),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: headerPillBg,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildPageArrowButton(
                                icon: Icons.keyboard_double_arrow_left_rounded,
                                enabled: _controller.canGoPrevious,
                                bgColor: arrowButtonBg,
                                iconColor: textCol,
                                onTap: _controller.previousPage,
                              ),
                              Expanded(
                                child: Text(
                                  '${_controller.pageNumber} de ${_controller.totalPages}',
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 22 * fScale,
                                    fontWeight: FontWeight.w400,
                                    color: textCol,
                                  ),
                                ),
                              ),
                              _buildPageArrowButton(
                                icon: Icons.keyboard_double_arrow_right_rounded,
                                enabled: _controller.canGoNext,
                                bgColor: arrowButtonBg,
                                iconColor: textCol,
                                onTap: _controller.nextPage,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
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

  Uint8List? _decodeTaskImage(AlternativeTaskItem task) {
    if (task.thumbnailBytes != null && task.thumbnailBytes!.isNotEmpty) {
      return task.thumbnailBytes;
    }
    final raw = task.imageBase64;
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final clean = (raw.contains(',') ? raw.split(',').last : raw)
          .replaceAll(RegExp(r'\s+'), '');
      return base64Decode(base64.normalize(clean));
    } catch (_) {
      return null;
    }
  }

  Widget _buildTaskCard({
    required AlternativeTaskItem task,
    required Color cardColor,
    required double btnScale,
    required double fScale,
    required VoidCallback onTap,
  }) {
    final Uint8List? imageBytes = _decodeTaskImage(task);
    final String? imageUrl = task.imageUrl;

    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(32),
      child: InkWell(
        borderRadius: BorderRadius.circular(32),
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(
            minHeight: 114 * btnScale,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 56 * btnScale,
                height: 56 * btnScale,
                decoration: BoxDecoration(
                  color: imageBytes != null ||
                      (imageUrl != null && imageUrl.isNotEmpty)
                      ? Colors.white
                      : Colors.white.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(18),
                ),
                clipBehavior: Clip.antiAlias,
                alignment: Alignment.center,
                child: imageBytes != null
                    ? Image.memory(
                  imageBytes,
                  fit: BoxFit.cover,
                  width: 56 * btnScale,
                  height: 56 * btnScale,
                )
                    : (imageUrl != null && imageUrl.isNotEmpty)
                    ? Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Icon(
                      task.fallbackIcon,
                      size: 32 * btnScale,
                      color: Colors.black87,
                    ),
                  ),
                )
                    : Icon(
                  task.fallbackIcon,
                  size: 32 * btnScale,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      task.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20 * fScale,
                        fontWeight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ),
                    if (task.hasSubtitle) ...[
                      const SizedBox(height: 4),
                      Text(
                        task.subtitle!.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14 * fScale,
                          fontWeight: FontWeight.w400,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                size: 30,
                color: Colors.white,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptySlotCard({
    required Color cardColor,
    required double btnScale,
  }) {
    return Container(
      constraints: BoxConstraints(
        minHeight: 114 * btnScale,
      ),
      decoration: BoxDecoration(
        color: cardColor.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(32),
      ),
    );
  }

  Widget _buildPageArrowButton({
    required IconData icon,
    required bool enabled,
    required Color bgColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Opacity(
      opacity: enabled ? 1.0 : 0.38,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(
            icon,
            size: 28,
            color: iconColor,
          ),
        ),
      ),
    );
  }
}