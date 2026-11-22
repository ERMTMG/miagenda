import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/pill_pagination.dart';
import '../components/arasaac_pictogram_box.dart';

class TaskStepViewItem {
  final String text;
  final String keyword;
  bool isCompleted;
  ArasaacPictogram? pictogram;
  String? directImageUrl;

  TaskStepViewItem({
    required this.text,
    required this.keyword,
    this.isCompleted = false,
    this.pictogram,
    this.directImageUrl,
  });

  String? get resolvedImageUrl => directImageUrl ?? pictogram?.imageUrl;
}

class AlternativePlanViewItem {
  final String title;
  final String? keyword;
  final String? directImageUrl;
  final List<TaskStepViewItem> steps;

  AlternativePlanViewItem({
    required this.title,
    this.keyword,
    this.directImageUrl,
    required this.steps,
  });
}

class TaskViewPage extends StatefulWidget {
  final String taskTitle;
  final String taskKeyword;
  final String? timeRange;
  final String? mainImageUrl;
  final List<TaskStepViewItem>? initialSteps;
  final List<AlternativePlanViewItem>? alternativePlans;
  final int initialCompletedSteps;
  final int totalStepsCount;

  const TaskViewPage({
    super.key,
    required this.taskTitle,
    required this.taskKeyword,
    this.timeRange,
    this.mainImageUrl,
    this.initialSteps,
    this.alternativePlans,
    this.initialCompletedSteps = 0,
    this.totalStepsCount = 3,
  });

  @override
  State<TaskViewPage> createState() => _TaskViewPageState();
}

class _TaskViewPageState extends State<TaskViewPage> {
  final ArasaacService _arasaacService = ArasaacService();

  ArasaacPictogram? _mainPictogram;
  ArasaacPictogram? _pictoReloj;
  ArasaacPictogram? _pictoVideo;

  late List<TaskStepViewItem> _steps;
  late List<AlternativePlanViewItem> _plans;

  // -1 = Pasos originales de la tarea; 0, 1, 2... = Índice del plan alternativo activo
  int _activePlanIndex = -1;

  bool _isLoading = true;
  int _currentPage = 0;
  static const int _itemsPerPage = 3;

  @override
  void initState() {
    super.initState();
    _initStepsAndPlans();
    _loadArasaacPictograms();
  }

  void _initStepsAndPlans() {
    final lower = widget.taskTitle.toLowerCase();

    if (widget.initialSteps != null && widget.initialSteps!.isNotEmpty) {
      _steps = widget.initialSteps!;
    } else if (lower.contains('dibujar')) {
      _steps = [
        TaskStepViewItem(
          text: 'Hacer un círculo.',
          keyword: 'papel',
          isCompleted: widget.initialCompletedSteps >= 1,
        ),
        TaskStepViewItem(
          text: 'Dibujar un palo.',
          keyword: 'círculo',
          isCompleted: widget.initialCompletedSteps >= 2,
        ),
        TaskStepViewItem(
          text: 'Hacer más palos.',
          keyword: 'línea',
          isCompleted: widget.initialCompletedSteps >= 3,
        ),
      ];
    } else {
      final int count =
      widget.totalStepsCount > 0 ? widget.totalStepsCount : 1;
      _steps = List.generate(
        count,
            (index) => TaskStepViewItem(
          text: 'Paso ${index + 1} de ${widget.taskTitle}.',
          keyword: widget.taskKeyword,
          isCompleted: index < widget.initialCompletedSteps,
        ),
      );
    }

    if (widget.alternativePlans != null) {
      _plans = widget.alternativePlans!;
    } else if (lower.contains('dibujar')) {
      _plans = [
        AlternativePlanViewItem(
          title: 'Colorear plantilla',
          keyword: 'colorear',
          steps: [
            TaskStepViewItem(
              text: 'Coger una plantilla impresa.',
              keyword: 'papel',
            ),
            TaskStepViewItem(
              text: 'Elegir lápices de colores.',
              keyword: 'lápiz',
            ),
            TaskStepViewItem(
              text: 'Colorear dentro del dibujo.',
              keyword: 'colorear',
            ),
          ],
        ),
      ];
    } else {
      _plans = [];
    }
  }

  Future<void> _loadArasaacPictograms() async {
    try {
      final fixedFutures = [
        _arasaacService.searchPictograms('reloj'),
        _arasaacService.searchPictograms('vídeo'),
      ];

      final bool needMainPicto = widget.mainImageUrl == null;
      final mainFuture = needMainPicto
          ? _arasaacService.searchPictograms(widget.taskKeyword)
          : Future.value(<ArasaacPictogram>[]);

      final allSteps = [
        ..._steps,
        ..._plans.expand((plan) => plan.steps),
      ];

      final stepFutures = allSteps
          .map((s) => s.resolvedImageUrl == null
          ? _arasaacService.searchPictograms(s.keyword)
          : Future.value(<ArasaacPictogram>[]))
          .toList();

      final results =
      await Future.wait([...fixedFutures, mainFuture, ...stepFutures]);

      if (!mounted) return;
      setState(() {
        if (results[0].isNotEmpty) _pictoReloj = results[0].first;
        if (results[1].isNotEmpty) _pictoVideo = results[1].first;
        if (needMainPicto && results[2].isNotEmpty) {
          _mainPictogram = results[2].first;
        }

        for (int i = 0; i < allSteps.length; i++) {
          final list = results[3 + i];
          if (list.isNotEmpty) {
            allSteps[i].pictogram = list.first;
          }
        }
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  int get _completedCount => _steps.where((s) => s.isCompleted).length;

  void _volverAtras() {
    Navigator.pop(context, _completedCount);
  }

  void _reproducirAudioPaso(TaskStepViewItem step, int numeroPaso) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.volume_up, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text('$numeroPaso. ${step.text}')),
          ],
        ),
        backgroundColor: AppColors.primaryLilac,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _onCannotDoTask() {
    final int nextPlanIndex = _activePlanIndex + 1;

    if (nextPlanIndex < _plans.length) {
      final nextPlan = _plans[nextPlanIndex];
      setState(() {
        _activePlanIndex = nextPlanIndex;
        _steps = nextPlan.steps.isNotEmpty
            ? nextPlan.steps
            : [
          TaskStepViewItem(
            text: nextPlan.title,
            keyword: nextPlan.keyword ?? nextPlan.title.toLowerCase(),
            directImageUrl: nextPlan.directImageUrl,
          ),
        ];
        _currentPage = 0;
      });

      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Plan alternativo ${nextPlanIndex + 1}: ${nextPlan.title}',
          ),
          backgroundColor: AppColors.primaryLilac,
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('No hay más planes alternativos'),
          content: Text(
            'Avisa a tu profesor para completar la tarea "${widget.taskTitle}".',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'Entendido',
                style: TextStyle(
                  color: AppColors.primaryLilac,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final int totalPages =
    _steps.isEmpty ? 1 : (_steps.length / _itemsPerPage).ceil();
    final int safePage = _currentPage.clamp(0, totalPages - 1);
    final int startIndex = safePage * _itemsPerPage;
    final int endIndex = (startIndex + _itemsPerPage > _steps.length)
        ? _steps.length
        : startIndex + _itemsPerPage;
    final List<TaskStepViewItem> pageSteps =
    _steps.isEmpty ? [] : _steps.sublist(startIndex, endIndex);

    final String? resolvedMainImage = _activePlanIndex >= 0 &&
        _plans[_activePlanIndex].directImageUrl != null
        ? _plans[_activePlanIndex].directImageUrl
        : (widget.mainImageUrl ?? _mainPictogram?.imageUrl);

    final String sectionHeaderTitle = _activePlanIndex >= 0
        ? 'Plan alt. ${_activePlanIndex + 1}: ${_plans[_activePlanIndex].title}'
        : 'Pasos de tarea';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _volverAtras();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: const SeluvisAppBar(title: 'Vista de tarea'),
        body: SafeArea(
          child: Padding(
            padding:
            const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
            child: Column(
              children: [
                // 1. CABECERA SUPERIOR: Botón circular volver a la izq + Título de tarea centrado
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _volverAtras,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black, width: 2.8),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.refresh_rounded,
                            size: 32,
                            color: Colors.black,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        _activePlanIndex >= 0
                            ? _plans[_activePlanIndex].title
                            : widget.taskTitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),

                const SizedBox(height: 4),

                // 2. PICTOGRAMA PRINCIPAL DE LA TAREA O DEL PLAN ALTERNATIVO
                ArasaacPictogramBox(
                  imageUrl: resolvedMainImage,
                  size: 96,
                  borderRadius: 16,
                  padding: 0,
                  backgroundColor: Colors.transparent,
                ),

                const SizedBox(height: 6),

                // 3. RELOJ + FRANJA HORARIA
                if (widget.timeRange != null && widget.timeRange!.isNotEmpty)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_pictoReloj != null)
                        Image.network(
                          _pictoReloj!.imageUrl,
                          width: 34,
                          height: 34,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.access_time,
                            size: 30,
                            color: Colors.black87,
                          ),
                        )
                      else
                        const Icon(
                          Icons.access_time,
                          size: 30,
                          color: Colors.black87,
                        ),
                      const SizedBox(width: 8),
                      Text(
                        widget.timeRange!.replaceAll('\n', ''),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),

                const SizedBox(height: 10),

                // 4. CONTENEDOR GRIS DE "PASOS DE TAREA" / "PLAN ALTERNATIVO"
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: AppColors.taskCardBg,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        // Cabecera lila suave
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: const BoxDecoration(
                            color: AppColors.softLilacPill,
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(14),
                              topRight: Radius.circular(14),
                            ),
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 44),
                              Expanded(
                                child: Text(
                                  sectionHeaderTitle,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w400,
                                    color: Colors.black,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              InkWell(
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                          'Reproduciendo vídeo explicativo...'),
                                      duration: Duration(seconds: 1),
                                    ),
                                  );
                                },
                                child: SizedBox(
                                  width: 44,
                                  height: 32,
                                  child: _pictoVideo != null
                                      ? Image.network(
                                    _pictoVideo!.imageUrl,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) =>
                                        Container(
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF3F51B5),
                                            borderRadius:
                                            BorderRadius.circular(4),
                                          ),
                                          child: const Icon(
                                            Icons.play_arrow,
                                            color: Colors.white,
                                          ),
                                        ),
                                  )
                                      : Container(
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF3F51B5),
                                      borderRadius:
                                      BorderRadius.circular(4),
                                    ),
                                    child: const Icon(
                                      Icons.play_arrow,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Lista de pasos de la página actual
                        Expanded(
                          child: _isLoading
                              ? const Center(
                            child: CircularProgressIndicator(
                                color: AppColors.primaryLilac),
                          )
                              : Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14.0, vertical: 6.0),
                            child: Column(
                              mainAxisAlignment:
                              MainAxisAlignment.spaceEvenly,
                              children: List.generate(
                                pageSteps.length,
                                    (index) {
                                  final globalIndex = startIndex + index;
                                  return _buildStepRow(
                                    step: pageSteps[index],
                                    stepNumber: globalIndex + 1,
                                  );
                                },
                              ),
                            ),
                          ),
                        ),

                        // Paginación inferior dentro de la tarjeta
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10.0, top: 4.0),
                          child: PillPagination(
                            currentPage: safePage,
                            totalPages: totalPages,
                            onPrevious: () =>
                                setState(() => _currentPage = safePage - 1),
                            onNext: () =>
                                setState(() => _currentPage = safePage + 1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // 5. BOTÓN INFERIOR "No puedo hacer esta tarea"
                SizedBox(
                  width: 310,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _onCannotDoTask,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryLilac,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'No puedo hacer esta tarea',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w400,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // PIE DE PÁGINA COPYRIGHT
      ),
    );
  }

  // Fila individual de cada paso
  Widget _buildStepRow({
    required TaskStepViewItem step,
    required int stepNumber,
  }) {
    return Row(
      children: [
        GestureDetector(
          onTap: () {
            setState(() {
              step.isCompleted = !step.isCompleted;
            });
          },
          child: SizedBox(
            width: 48,
            height: 48,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.black, width: 2.2),
                  ),
                ),
                if (step.isCompleted)
                  const Positioned(
                    top: -4,
                    child: Icon(
                      Icons.check_rounded,
                      size: 46,
                      color: AppColors.completedGreen,
                    ),
                  ),
              ],
            ),
          ),
        ),

        const SizedBox(width: 8),

        ArasaacPictogramBox(
          imageUrl: step.resolvedImageUrl,
          size: 62,
          borderRadius: 12,
          padding: 0,
          backgroundColor: Colors.transparent,
        ),

        const SizedBox(width: 8),

        Expanded(
          child: Text(
            '$stepNumber. ${step.text}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: Colors.black87,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),

        const SizedBox(width: 6),

        InkWell(
          customBorder: const CircleBorder(),
          onTap: () => _reproducirAudioPaso(step, stepNumber),
          child: Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.primaryLilac,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.volume_up_outlined,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ),
      ],
    );
  }
}