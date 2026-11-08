import 'package:flutter/material.dart';

// Colores Sikkens
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); // lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class UserViewForProPage extends StatefulWidget {
  final Map<String, dynamic> studentData;

  const UserViewForProPage({super.key, required this.studentData});

  @override
  State<UserViewForProPage> createState() => _UserViewForProPageState();
}

class _UserViewForProPageState extends State<UserViewForProPage> {
  late TextEditingController _studentNameController;

  // Listas editables para las secciones dinámicas
  List<TextEditingController> _classesControllers = [];
  List<TextEditingController> _allergensControllers = [];
  List<TextEditingController> _tutorsControllers = [];

  // Pestaña activa ('Clases', 'Alergenos', 'Tutor')
  String _activeTab = 'Clases';

  // Datos de la agenda del alumno (mapeados por hora completa de 00:00 a 23:00)
  final Map<int, Map<String, dynamic>> _agendaByHour = {
    9: {'icon': Icons.draw, 'label': 'Dibujar'},
    10: {'icon': Icons.shopping_basket, 'label': 'Recoger'},
    11: {'icon': Icons.directions_run, 'label': 'Recreo / Patio'},
    12: {'icon': Icons.restaurant, 'label': 'Comedor'},
  };

  @override
  void initState() {
    super.initState();

    final name = widget.studentData['name'] ?? widget.studentData['user_name'] ?? 'Alumno';
    _studentNameController = TextEditingController(text: name);

    // Cargar clases
    List dynamicClasses = widget.studentData['classes'] ?? ['Matemáticas I', 'Taller Informática'];
    _classesControllers = dynamicClasses.map((c) => TextEditingController(text: c.toString())).toList();

    // Cargar alérgenos
    List dynamicAllergens = widget.studentData['allergens'] ?? ['Gluten', 'Lactosa'];
    _allergensControllers = dynamicAllergens.map((a) => TextEditingController(text: a.toString())).toList();

    // Cargar tutores
    List dynamicTutors = widget.studentData['tutors'] ?? ['María López (Madre)'];
    _tutorsControllers = dynamicTutors.map((t) => TextEditingController(text: t.toString())).toList();
  }

  @override
  void dispose() {
    _studentNameController.dispose();
    for (var c in _classesControllers) {
      c.dispose();
    }
    for (var a in _allergensControllers) {
      a.dispose();
    }
    for (var t in _tutorsControllers) {
      t.dispose();
    }
    super.dispose();
  }

  void _addItem(List<TextEditingController> list) {
    setState(() {
      list.add(TextEditingController());
    });
  }

  void _removeItem(List<TextEditingController> list, int index) {
    if (list.length > 1) {
      setState(() {
        list[index].dispose();
        list.removeAt(index);
      });
    }
  }

  void _saveChanges() {
    final updatedData = {
      'name': _studentNameController.text.trim(),
      'classes': _classesControllers.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList(),
      'allergens': _allergensControllers.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList(),
      'tutors': _tutorsControllers.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList(),
    };

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Información de "${updatedData['name']}" actualizada'),
        backgroundColor: Colors.green,
      ),
    );

    Navigator.pop(context, updatedData);
  }

  @override
  Widget build(BuildContext context) {
    final String studentName = _studentNameController.text.isNotEmpty ? _studentNameController.text : 'Alumno';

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
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 10),

              // Cabecera: Avatar circular y Nombre del Alumno
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: Colors.grey[300],
                    child: const Icon(Icons.person, size: 48, color: Colors.grey),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      studentName,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Botones Píldora: Clases | Alergenos | Tutor
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  children: ['Clases', 'Alergenos', 'Tutor'].map((tab) {
                    final isSelected = _activeTab == tab;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _activeTab = tab;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.grey[400] : Colors.transparent,
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: Text(
                            tab,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: Colors.black,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),

              // Sección de Contenido Editable según la Pestaña Activa
              _buildActiveTabSection(),
              const SizedBox(height: 24),

              // Agenda de Alumno (con scroll interno de 00:00 a 24:00)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.calendar_month_outlined, size: 26, color: Colors.black),
                        const SizedBox(width: 8),
                        Text(
                          'Agenda de $studentName',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.black,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Lista scrollable con todas las horas del día (00:00 a 23:00)
                    SizedBox(
                      height: 280, // Altura del área scrollable de la agenda
                      child: Scrollbar(
                        thumbVisibility: true,
                        child: ListView.separated(
                          itemCount: 24, // 24 horas del día
                          separatorBuilder: (context, index) => const Divider(height: 1, color: Colors.grey),
                          itemBuilder: (context, hour) {
                            final String timeString = '${hour.toString().padLeft(2, '0')}:00';
                            final taskData = _agendaByHour[hour];

                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 55,
                                    child: Text(
                                      timeString,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  if (taskData != null && taskData['icon'] != null)
                                    Icon(taskData['icon'], size: 22, color: Colors.black)
                                  else
                                    const SizedBox(width: 22),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      taskData != null ? (taskData['label'] ?? '') : '',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Botón Terminado
              Align(
                alignment: Alignment.center,
                child: ElevatedButton(
                  onPressed: _saveChanges,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[300],
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    elevation: 0,
                  ),
                  child: const Text('Terminado', style: TextStyle(fontSize: 13)),
                ),
              ),
            ],
          ),
        ),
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

  // Construye el bloque de edición dinámico según la pestaña seleccionada
  Widget _buildActiveTabSection() {
    List<TextEditingController> currentList;
    String sectionTitle;
    String addText;

    if (_activeTab == 'Clases') {
      currentList = _classesControllers;
      sectionTitle = 'Clases asignadas';
      addText = 'Añadir clase';
    } else if (_activeTab == 'Alergenos') {
      currentList = _allergensControllers;
      sectionTitle = 'Alérgenos / Necesidades dietéticas';
      addText = 'Añadir alérgeno';
    } else {
      currentList = _tutorsControllers;
      sectionTitle = 'Tutores a cargo';
      addText = 'Añadir tutor';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            sectionTitle,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black),
          ),
          const SizedBox(height: 12),
          ...List.generate(currentList.length, (index) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: TextFormField(
                controller: currentList[index],
                decoration: InputDecoration(
                  filled: true,
                  fillColor: Colors.grey[400],
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(20),
                    borderSide: BorderSide.none,
                  ),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.black54, size: 20),
                    onPressed: () => _removeItem(currentList, index),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 6),
          ElevatedButton.icon(
            onPressed: () => _addItem(currentList),
            icon: const Icon(Icons.add_circle, color: Colors.white, size: 20),
            label: Text(
              addText,
              style: const TextStyle(color: Colors.white, fontSize: 13),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: ICON_COLORS.withOpacity(0.5),
              minimumSize: const Size.fromHeight(40),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }
}