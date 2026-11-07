import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

// Colores Sikkens
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); // lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

// Clase auxiliar para representar cada paso o plan alternativo
class TaskStepItem {
  TextEditingController textController;
  File? imageFile;

  TaskStepItem({required this.textController, this.imageFile});
}

class AddTaskPage extends StatefulWidget {
  const AddTaskPage({super.key});

  @override
  State<AddTaskPage> createState() => _AddTaskPageState();
}

class _AddTaskPageState extends State<AddTaskPage> {
  final _formKey = GlobalKey<FormState>();

  // Controladores principales
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _typeController = TextEditingController();

  // Fechas de inicio y fin
  DateTime? _startDate;
  DateTime? _endDate;

  // Pictograma principal
  File? _mainPictogram;
  final ImagePicker _picker = ImagePicker();

  // Listas dinámicas para "Pasos a seguir" y "Planes alternativos"
  final List<TaskStepItem> _steps = [
    TaskStepItem(textController: TextEditingController())
  ];
  final List<TaskStepItem> _alternativePlans = [
    TaskStepItem(textController: TextEditingController())
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _typeController.dispose();
    for (var step in _steps) {
      step.textController.dispose();
    }
    for (var plan in _alternativePlans) {
      plan.textController.dispose();
    }
    super.dispose();
  }

  // Selección de fechas
  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: ICON_COLORS,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  // Muestra el panel deslizante (Slide Window) calcado al diseño
  void _showPictogramSlideSheet({TaskStepItem? targetStep}) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'PictogramSheet',
      barrierColor: Colors.black45,
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) {
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: MediaQuery.of(context).size.width * 0.82,
              height: MediaQuery.of(context).size.height,
              color: const Color(0xFFEFEBE8),
              child: SafeArea(
                child: Row(
                  children: [
                    // Barra lateral izquierda lila con pestañas
                    Container(
                      width: 60,
                      margin: const EdgeInsets.symmetric(vertical: 20),
                      decoration: BoxDecoration(
                        color: ICON_COLORS.withOpacity(0.35),
                        borderRadius: const BorderRadius.only(
                          topRight: Radius.circular(20),
                          bottomRight: Radius.circular(20),
                        ),
                      ),
                      child: Column(
                        children: [
                          const SizedBox(height: 30),
                          IconButton(
                            icon: const Icon(Icons.star_border, size: 30, color: Colors.black87),
                            onPressed: () {},
                          ),
                          const SizedBox(height: 25),
                          IconButton(
                            icon: const Icon(Icons.add, size: 32, color: Colors.black87),
                            onPressed: () async {
                              final XFile? picked = await _picker.pickImage(source: ImageSource.gallery);
                              if (picked != null) {
                                setState(() {
                                  if (targetStep != null) {
                                    targetStep.imageFile = File(picked.path);
                                  } else {
                                    _mainPictogram = File(picked.path);
                                  }
                                });
                                Navigator.pop(context);
                              }
                            },
                          ),
                          const SizedBox(height: 25),
                          IconButton(
                            icon: const Icon(Icons.history, size: 30, color: Colors.black87),
                            onPressed: () {},
                          ),
                        ],
                      ),
                    ),

                    // Contenido principal de selección
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                        child: Column(
                          children: [
                            // Botón Cerrar X
                            Align(
                              alignment: Alignment.topRight,
                              child: IconButton(
                                icon: const Icon(Icons.close, size: 28, color: Colors.black),
                                onPressed: () => Navigator.pop(context),
                              ),
                            ),

                            const Text(
                              'Seleccionar pictograma',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 16),

                            // Campo Buscar pictograma...
                            TextFormField(
                              decoration: InputDecoration(
                                hintText: 'Buscar pictograma...',
                                prefixIcon: const Icon(Icons.search, color: Colors.black54),
                                filled: true,
                                fillColor: Colors.grey[350],
                                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(25),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Rejilla de pictogramas ficticios (Grid)
                            Expanded(
                              child: GridView.builder(
                                itemCount: 9,
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: 1.0,
                                ),
                                itemBuilder: (context, index) {
                                  return GestureDetector(
                                    onTap: () {
                                      // Acción al seleccionar un pictograma de la lista
                                      Navigator.pop(context);
                                    },
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: Colors.grey[400],
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: const Icon(Icons.image_outlined, color: Colors.white, size: 32),
                                    ),
                                  );
                                },
                              ),
                            ),

                            // Botón Añadir pictograma de ARASAAC
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12.0),
                              child: ElevatedButton(
                                onPressed: () {},
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: ICON_COLORS,
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size.fromHeight(42),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  elevation: 0,
                                ),
                                child: const Text(
                                  'Añadir pictograma de ARASAAC',
                                  style: TextStyle(fontSize: 12),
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
          ),
        );
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(anim1),
          child: child,
        );
      },
    );
  }

  void _saveTask() {
    if (_formKey.currentState!.validate()) {
      final newTask = {
        'name': _nameController.text.trim(),
        'type': _typeController.text.trim(),
        'startDate': _startDate?.toIso8601String(),
        'endDate': _endDate?.toIso8601String(),
        'mainPictogram': _mainPictogram?.path,
        'steps': _steps.map((s) => {
          'text': s.textController.text.trim(),
          'image': s.imageFile?.path,
        }).toList(),
        'alternativePlans': _alternativePlans.map((p) => {
          'text': p.textController.text.trim(),
          'image': p.imageFile?.path,
        }).toList(),
      };

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tarea "${newTask['name']}" guardada correctamente'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, newTask);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const CircleAvatar(
              backgroundColor: ICON_COLORS,
              child: Text('Logo', style: TextStyle(color: Colors.white, fontSize: 10)),
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.account_circle_outlined, color: Colors.black, size: 36),
            onPressed: () {},
          ),
        ],
        backgroundColor: ICON_COLORS,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(height: 10),
                const Text(
                  'Crear nueva tarea',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 20),

                // Campo Nombre
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    hintText: 'Nombre',
                    filled: true,
                    fillColor: Colors.grey[300],
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'Por favor, mete el nombre' : null,
                ),
                const SizedBox(height: 12),

                // Campo Tipo
                TextFormField(
                  controller: _typeController,
                  decoration: InputDecoration(
                    hintText: 'Tipo',
                    filled: true,
                    fillColor: Colors.grey[300],
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Selectores de Fechas Inicio y Fin
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => _selectDate(context, true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _startDate != null
                                    ? '${_startDate!.day}/${_startDate!.month}/${_startDate!.year}'
                                    : 'Inicio',
                                style: const TextStyle(color: Colors.black87),
                              ),
                              const Icon(Icons.calendar_today_outlined, size: 20, color: Colors.black54),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: InkWell(
                        onTap: () => _selectDate(context, false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _endDate != null
                                    ? '${_endDate!.day}/${_endDate!.month}/${_endDate!.year}'
                                    : 'Fin',
                                style: const TextStyle(color: Colors.black87),
                              ),
                              const Icon(Icons.calendar_today_outlined, size: 20, color: Colors.black54),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Recuadro Seleccionar Pictograma Principal que abre el Slide Sheet
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () => _showPictogramSlideSheet(),
                      child: Container(
                        width: 110,
                        height: 95,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey[400]!),
                        ),
                        child: _mainPictogram != null
                            ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.file(_mainPictogram!, fit: BoxFit.cover),
                        )
                            : const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate_outlined, size: 48, color: Colors.black87),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    GestureDetector(
                      onTap: () => _showPictogramSlideSheet(),
                      child: const Text(
                        'Seleccionar pictograma',
                        style: TextStyle(fontSize: 13, color: Colors.black87),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Bloque: Pasos a seguir
                _buildStepSection(
                  title: 'Pasos a seguir',
                  items: _steps,
                  onAdd: () {
                    setState(() {
                      _steps.add(TaskStepItem(textController: TextEditingController()));
                    });
                  },
                  onRemove: (index) {
                    if (_steps.length > 1) {
                      setState(() {
                        _steps[index].textController.dispose();
                        _steps.removeAt(index);
                      });
                    }
                  },
                ),
                const SizedBox(height: 20),

                // Bloque: Planes alternativos
                _buildStepSection(
                  title: 'Planes alternativos',
                  items: _alternativePlans,
                  onAdd: () {
                    setState(() {
                      _alternativePlans.add(TaskStepItem(textController: TextEditingController()));
                    });
                  },
                  onRemove: (index) {
                    if (_alternativePlans.length > 1) {
                      setState(() {
                        _alternativePlans[index].textController.dispose();
                        _alternativePlans.removeAt(index);
                      });
                    }
                  },
                ),
                const SizedBox(height: 24),

                // Botón Terminado
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: _saveTask,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[300],
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      elevation: 0,
                    ),
                    child: const Text('Terminado', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      // Botón flotante Volver a la izquierda
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.pop(context);
        },
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.arrow_back),
        label: const Text('Volver'),
      ),

      // Pie de página Copyright
      bottomNavigationBar: Container(
        color: Colors.grey[300],
        padding: const EdgeInsets.all(10.0),
        child: const Text(
          '© Copyright Seluvis, 2026',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black87, fontSize: 11),
        ),
      ),
    );
  }

  Widget _buildStepSection({
    required String title,
    required List<TaskStepItem> items,
    required VoidCallback onAdd,
    required Function(int) onRemove,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14, color: Colors.black),
          ),
          const SizedBox(height: 12),
          ...List.generate(items.length, (index) {
            final item = items[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: item.textController,
                      decoration: InputDecoration(
                        hintText: '${index + 1}. Escribir paso...',
                        filled: true,
                        fillColor: Colors.grey[400],
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(20),
                          borderSide: BorderSide.none,
                        ),
                        prefixIcon: IconButton(
                          icon: Icon(
                            item.imageFile != null ? Icons.image : Icons.add_photo_alternate_outlined,
                            color: Colors.black87,
                            size: 20,
                          ),
                          onPressed: () => _showPictogramSlideSheet(targetStep: item),
                        ),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.black54, size: 20),
                          onPressed: () => onRemove(index),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_circle, color: Colors.white, size: 22),
            label: const Text(
              'Añadir más',
              style: TextStyle(color: Colors.white, fontSize: 14),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: ICON_COLORS.withOpacity(0.5),
              minimumSize: const Size.fromHeight(42),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }
}