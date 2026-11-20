import 'package:flutter/material.dart';
import '../api/arasaac_service.dart';
import '../api/class_service.dart';
import '../api/admin_service.dart';

const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0);

class EditClassPage extends StatefulWidget {
  final Map<String, dynamic> classData;

  const EditClassPage({super.key, required this.classData});

  @override
  State<EditClassPage> createState() => _EditClassPageState();
}

class _EditClassPageState extends State<EditClassPage> {
  final _formKey = GlobalKey<FormState>();

  // Identificador de la clase
  late final int _classId;

  // Controladores básicos
  final TextEditingController _classNameController = TextEditingController();
  final TextEditingController _pictogramIdController = TextEditingController();
  final TextEditingController _classGradeController = TextEditingController();

  String? _pictogramPreviewUrl;
  bool _isLoading = true;
  bool _isSaving = false;

  final List<TextEditingController> _teachersControllers = [];
  final List<TextEditingController> _studentsControllers = [];

  List<dynamic> _profesoresDisponibles = [];
  List<dynamic> _alumnosDisponibles = [];
  List<int> _oldMemberIds = [];

  @override
  void initState() {
    super.initState();
    // 1. Extraemos el ID numérico
    _classId = widget.classData['id'];

    // 2. Ahora el nombre SÍ se puede meter en un controlador para editarlo
    _classNameController.text = (widget.classData['className'] ?? widget.classData['name'] ?? '').toString();
    _pictogramIdController.text = (widget.classData['pictogramId'] ?? '').toString();
    _classGradeController.text = (widget.classData['classGrade'] ?? '').toString();

    _pictogramIdController.addListener(_onPictogramIdChanged);
    _onPictogramIdChanged();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    final todosLosUsuarios = await AdminService().obtenerUsuarios();

    // Usamos el _classId para buscar miembros
    final miembrosActuales = await ClassService().getMiembrosClase(_classId);
    _oldMemberIds = miembrosActuales;

    _teachersControllers.clear();
    _studentsControllers.clear();

    for (int id in miembrosActuales) {
      final user = todosLosUsuarios.firstWhere((u) => u['id'] == id, orElse: () => null);
      if (user != null) {
        if (user['userRole'] == 'professional') {
          _teachersControllers.add(TextEditingController(text: user['username']?.toString() ?? ''));
        } else if (user['userRole'] == 'student') {
          _studentsControllers.add(TextEditingController(text: user['username']?.toString() ?? ''));
        }
      }
    }

    if (_teachersControllers.isEmpty) _teachersControllers.add(TextEditingController());
    if (_studentsControllers.isEmpty) _studentsControllers.add(TextEditingController());

    setState(() {
      _profesoresDisponibles = todosLosUsuarios.where((u) => u['userRole'] == 'professional').toList();
      _alumnosDisponibles = todosLosUsuarios.where((u) => u['userRole'] == 'student').toList();
      _isLoading = false;
    });
  }

  void _onPictogramIdChanged() {
    final text = _pictogramIdController.text.trim();
    final id = int.tryParse(text);
    setState(() {
      _pictogramPreviewUrl = (id != null) ? 'https://api.arasaac.org/v1/pictograms/$id?download=false' : null;
    });
  }

  @override
  void dispose() {
    _pictogramIdController.removeListener(_onPictogramIdChanged);
    _classNameController.dispose();
    _pictogramIdController.dispose();
    _classGradeController.dispose();
    for (var c in _teachersControllers) { c.dispose(); }
    for (var c in _studentsControllers) { c.dispose(); }
    super.dispose();
  }

  void _addTeacherField() => setState(() => _teachersControllers.add(TextEditingController()));
  void _removeTeacherField(int index) {
    if (_teachersControllers.length > 1) {
      setState(() { _teachersControllers[index].dispose(); _teachersControllers.removeAt(index); });
    }
  }

  void _addStudentField() => setState(() => _studentsControllers.add(TextEditingController()));
  void _removeStudentField(int index) {
    if (_studentsControllers.length > 1) {
      setState(() { _studentsControllers[index].dispose(); _studentsControllers.removeAt(index); });
    }
  }

  void _showPictogramSearchDialog() {
    final searchController = TextEditingController();
    List<ArasaacPictogram> searchResults = [];
    bool isSearching = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Buscar pictograma ARASAAC', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: double.maxFinite,
              height: 400,
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: searchController,
                          decoration: InputDecoration(
                            hintText: 'Ej: colegio...',
                            filled: true, fillColor: Colors.grey[200],
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                          ),
                          onFieldSubmitted: (_) async {
                            if (searchController.text.isEmpty) return;
                            setModalState(() => isSearching = true);
                            final res = await ArasaacService().searchPictograms(searchController.text.trim());
                            setModalState(() { searchResults = res; isSearching = false; });
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (isSearching) const Expanded(child: Center(child: CircularProgressIndicator(color: ICON_COLORS)))
                  else if (searchResults.isEmpty) const Expanded(child: Center(child: Text('Escribe para buscar')))
                  else Expanded(
                      child: GridView.builder(
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10),
                        itemCount: searchResults.length,
                        itemBuilder: (context, index) {
                          final picto = searchResults[index];
                          return GestureDetector(
                            onTap: () {
                              _pictogramIdController.text = picto.id.toString();
                              Navigator.pop(context);
                            },
                            child: Container(
                              decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(12)),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Expanded(child: Image.network(picto.imageUrl)),
                                  Text(picto.keyword, style: const TextStyle(fontSize: 10), overflow: TextOverflow.ellipsis),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _updateClass() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    // Mandamos también el className ahora que se puede editar
    final grade = _classGradeController.text.trim();
    final successPut = await ClassService().updateClass(_classId, {
      'className': _classNameController.text.trim(),
      'pictogramId': _pictogramIdController.text.trim(),
      'classGrade': grade.isEmpty ? null : grade,
    });

    if (!successPut) {
      setState(() => _isSaving = false);
      messenger.showSnackBar(const SnackBar(content: Text('Error al actualizar datos de la clase'), backgroundColor: Colors.red));
      return;
    }

    List<int> currentMemberIds = [];

    for (var controller in _teachersControllers) {
      final name = controller.text.trim().toLowerCase();
      if (name.isNotEmpty) {
        final match = _profesoresDisponibles.firstWhere((e) => (e['username'] ?? '').toString().toLowerCase() == name, orElse: () => null);
        if (match != null) currentMemberIds.add(match['id']);
      }
    }

    for (var controller in _studentsControllers) {
      final name = controller.text.trim().toLowerCase();
      if (name.isNotEmpty) {
        final match = _alumnosDisponibles.firstWhere((e) => (e['username'] ?? '').toString().toLowerCase() == name, orElse: () => null);
        if (match != null) currentMemberIds.add(match['id']);
      }
    }

    List<int> toAdd = currentMemberIds.where((id) => !_oldMemberIds.contains(id)).toList();
    List<int> toRemove = _oldMemberIds.where((id) => !currentMemberIds.contains(id)).toList();

    // Usamos el _classId para añadir o borrar miembros
    for (int id in toAdd) {
      await ClassService().anadirMiembroClase(_classId, id);
    }
    for (int id in toRemove) {
      await ClassService().eliminarMiembroClase(_classId, id);
    }

    if (!mounted) return;
    messenger.showSnackBar(const SnackBar(content: Text('Clase modificada correctamente'), backgroundColor: Colors.green));
    navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Modificar clase'),
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.fill,
            errorBuilder: (_, __, ___) => const Icon(Icons.school, color: Colors.white),
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: ICON_COLORS))
            : SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const Text('Modificar clase', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),

                // Campo: Nombre (¡Ahora editable!)
                TextFormField(
                  controller: _classNameController,
                  decoration: InputDecoration(
                    labelText: 'Nombre de la clase',
                    filled: true, fillColor: Colors.grey[300],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                  ),
                  validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'Introduce el nombre de la clase' : null,
                ),
                const SizedBox(height: 20),

                // Campo: Curso / Grado
                TextFormField(
                  controller: _classGradeController,
                  decoration: InputDecoration(
                    labelText: 'Curso / Grado (Opcional)',
                    filled: true, fillColor: Colors.grey[300],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 20),

                // Selector ARASAAC
                Row(
                  children: [
                    GestureDetector(
                      onTap: _showPictogramSearchDialog,
                      child: Container(
                        width: 90, height: 90,
                        decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(12)),
                        child: _pictogramPreviewUrl != null
                            ? Padding(padding: const EdgeInsets.all(6.0), child: Image.network(_pictogramPreviewUrl!))
                            : const Icon(Icons.image_outlined, size: 48, color: Colors.grey),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _pictogramIdController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Pictograma ID',
                          filled: true, fillColor: Colors.grey[300],
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                          suffixIcon: IconButton(icon: const Icon(Icons.search), onPressed: _showPictogramSearchDialog),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 30),

                // Bloque Profesores
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(25)),
                  child: Column(
                    children: [
                      const Text('Profesores de la clase', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      ...List.generate(_teachersControllers.length, (index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Autocomplete<String>(
                            initialValue: TextEditingValue(text: _teachersControllers[index].text),
                            optionsBuilder: (textEditingValue) {
                              if (textEditingValue.text.isEmpty) return const Iterable<String>.empty();
                              return _profesoresDisponibles
                                  .map((e) => (e['username'] ?? '').toString())
                                  .where((nombre) => nombre.toLowerCase().contains(textEditingValue.text.toLowerCase()));
                            },
                            onSelected: (selection) => _teachersControllers[index].text = selection,
                            fieldViewBuilder: (context, autoController, focusNode, onFieldSubmitted) {
                              return TextFormField(
                                controller: autoController, focusNode: focusNode,
                                onChanged: (texto) => _teachersControllers[index].text = texto,
                                decoration: InputDecoration(
                                  hintText: 'Nombre del profesor...',
                                  filled: true, fillColor: Colors.grey[400],
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                                  suffixIcon: IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.black54),
                                    onPressed: () => _removeTeacherField(index),
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: _addTeacherField,
                        icon: const Icon(Icons.add_circle, color: Colors.white),
                        label: const Text('Añadir profesor', style: TextStyle(color: Colors.white)),
                        style: ElevatedButton.styleFrom(backgroundColor: ICON_COLORS.withOpacity(0.5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Bloque Alumnos
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(25)),
                  child: Column(
                    children: [
                      const Text('Alumnos de la clase', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      ...List.generate(_studentsControllers.length, (index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Autocomplete<String>(
                            initialValue: TextEditingValue(text: _studentsControllers[index].text),
                            optionsBuilder: (textEditingValue) {
                              if (textEditingValue.text.isEmpty) return const Iterable<String>.empty();
                              return _alumnosDisponibles
                                  .map((e) => (e['username'] ?? '').toString())
                                  .where((nombre) => nombre.toLowerCase().contains(textEditingValue.text.toLowerCase()));
                            },
                            onSelected: (selection) => _studentsControllers[index].text = selection,
                            fieldViewBuilder: (context, autoController, focusNode, onFieldSubmitted) {
                              return TextFormField(
                                controller: autoController, focusNode: focusNode,
                                onChanged: (texto) => _studentsControllers[index].text = texto,
                                decoration: InputDecoration(
                                  hintText: 'Nombre del alumno...',
                                  filled: true, fillColor: Colors.grey[400],
                                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                                  suffixIcon: IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.black54),
                                    onPressed: () => _removeStudentField(index),
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: _addStudentField,
                        icon: const Icon(Icons.add_circle, color: Colors.white),
                        label: const Text('Añadir alumno', style: TextStyle(color: Colors.white)),
                        style: ElevatedButton.styleFrom(backgroundColor: ICON_COLORS.withOpacity(0.5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _updateClass,
                    style: ElevatedButton.styleFrom(backgroundColor: ICON_COLORS, padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12)),
                    child: _isSaving
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Guardar cambios', style: TextStyle(color: Colors.white, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.pop(context),
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.arrow_back),
        label: const Text('Volver'),
      ),
    );
  }
}