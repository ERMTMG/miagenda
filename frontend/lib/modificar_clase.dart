import 'package:flutter/material.dart';
import 'api/arasaac_service.dart';
import 'api/class_service.dart';
import 'api/admin_service.dart';

const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0);
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class EditClassPage extends StatefulWidget {
  final Map<String, dynamic> classData;

  const EditClassPage({super.key, required this.classData});

  @override
  State<EditClassPage> createState() => _EditClassPageState();
}

class _EditClassPageState extends State<EditClassPage> {
  final _formKey = GlobalKey<FormState>();

  // Controladores básicos
  late final String _className; // El nombre no se cambia porque es el ID en la URL
  final TextEditingController _pictogramIdController = TextEditingController();
  final TextEditingController _classGradeController = TextEditingController();

  String? _pictogramPreviewUrl;
  bool _isLoading = true;
  bool _isSaving = false;

  // Controladores de listas dinámicas
  final List<TextEditingController> _teachersControllers = [];
  final List<TextEditingController> _studentsControllers = [];

  List<dynamic> _profesoresDisponibles = [];
  List<dynamic> _alumnosDisponibles = [];
  List<int> _oldMemberIds = []; // Para saber a quién borrar luego

  @override
  void initState() {
    super.initState();
    _className = (widget.classData['className'] ?? widget.classData['name'] ?? '').toString();
    _pictogramIdController.text = (widget.classData['pictogramId'] ?? '').toString();
    _classGradeController.text = (widget.classData['classGrade'] ?? '').toString();

    _pictogramIdController.addListener(_onPictogramIdChanged);
    _onPictogramIdChanged(); // Cargar la imagen inicial
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    // 1. Obtener todos los usuarios de la base de datos
    final todosLosUsuarios = await AdminService().obtenerUsuarios();

    // 2. Obtener quién está metido ahora mismo en la clase
    final miembrosActuales = await ClassService().getMiembrosClase(_className);
    _oldMemberIds = miembrosActuales;

    _teachersControllers.clear();
    _studentsControllers.clear();

    // 3. Traducir IDs a nombres y colocarlos en la lista correcta (Profesor o Alumno)
    for (int id in miembrosActuales) {
      final user = todosLosUsuarios.firstWhere((u) => u['id'] == id, orElse: () => null);
      if (user != null) {
        if (user['role'] == 'professional') {
          _teachersControllers.add(TextEditingController(text: user['name']?.toString() ?? ''));
        } else if (user['role'] == 'student') {
          _studentsControllers.add(TextEditingController(text: user['name']?.toString() ?? ''));
        }
      }
    }

    // Si las listas están vacías, dejamos un campo en blanco para que puedan escribir
    if (_teachersControllers.isEmpty) _teachersControllers.add(TextEditingController());
    if (_studentsControllers.isEmpty) _studentsControllers.add(TextEditingController());

    setState(() {
      _profesoresDisponibles = todosLosUsuarios.where((u) => u['role'] == 'professional').toList();
      _alumnosDisponibles = todosLosUsuarios.where((u) => u['role'] == 'student').toList();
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
    _pictogramIdController.dispose();
    _classGradeController.dispose();
    for (var c in _teachersControllers) { c.dispose(); }
    for (var c in _studentsControllers) { c.dispose(); }
    super.dispose();
  }

  // --- MÉTODOS DE LISTAS DINÁMICAS ---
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

  // --- BUSCADOR ARASAAC ---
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

  // --- GUARDADO Y DIFERENCIAS ---
  Future<void> _updateClass() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    // 1. Actualizamos datos genéricos (PUT)
    final grade = _classGradeController.text.trim();
    final successPut = await ClassService().updateClass(_className, {
      'pictogramId': _pictogramIdController.text.trim(),
      'classGrade': grade.isEmpty ? null : grade,
    });

    if (!successPut) {
      setState(() => _isSaving = false);
      messenger.showSnackBar(const SnackBar(content: Text('Error al actualizar datos de la clase'), backgroundColor: Colors.red));
      return;
    }

    // 2. Extraer todos los IDs seleccionados en las cajas de texto
    List<int> currentMemberIds = [];

    for (var controller in _teachersControllers) {
      final name = controller.text.trim().toLowerCase();
      if (name.isNotEmpty) {
        final match = _profesoresDisponibles.firstWhere((e) => (e['name'] ?? '').toString().toLowerCase() == name, orElse: () => null);
        if (match != null) currentMemberIds.add(match['id']);
      }
    }

    for (var controller in _studentsControllers) {
      final name = controller.text.trim().toLowerCase();
      if (name.isNotEmpty) {
        final match = _alumnosDisponibles.firstWhere((e) => (e['name'] ?? '').toString().toLowerCase() == name, orElse: () => null);
        if (match != null) currentMemberIds.add(match['id']);
      }
    }

    // 3. Busca las diferencias (Diff) para llamar a la API
    List<int> toAdd = currentMemberIds.where((id) => !_oldMemberIds.contains(id)).toList();
    List<int> toRemove = _oldMemberIds.where((id) => !currentMemberIds.contains(id)).toList();

    for (int id in toAdd) {
      await ClassService().anadirMiembroClase(_className, id);
    }
    for (int id in toRemove) {
      await ClassService().eliminarMiembroClase(_className, id);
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

                // Campo: Nombre (Solo Lectura, es el ID)
                TextFormField(
                  initialValue: _className,
                  readOnly: true,
                  decoration: InputDecoration(
                    labelText: 'Nombre de la clase (Fijo)',
                    filled: true, fillColor: Colors.grey[300],
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                  ),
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
                            optionsBuilder: (textEditingValue) {
                              if (textEditingValue.text.isEmpty) return const Iterable<String>.empty();
                              return _profesoresDisponibles
                                  .map((e) => (e['name'] ?? '').toString())
                                  .where((nombre) => nombre.toLowerCase().contains(textEditingValue.text.toLowerCase()));
                            },
                            fieldViewBuilder: (context, autoController, focusNode, onFieldSubmitted) {
                              if (autoController.text != _teachersControllers[index].text) {
                                autoController.text = _teachersControllers[index].text;
                              }
                              autoController.addListener(() => _teachersControllers[index].text = autoController.text);
                              return TextFormField(
                                controller: autoController, focusNode: focusNode,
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
                            onSelected: (selection) => _teachersControllers[index].text = selection,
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
                            optionsBuilder: (textEditingValue) {
                              if (textEditingValue.text.isEmpty) return const Iterable<String>.empty();
                              return _alumnosDisponibles
                                  .map((e) => (e['name'] ?? '').toString())
                                  .where((nombre) => nombre.toLowerCase().contains(textEditingValue.text.toLowerCase()));
                            },
                            fieldViewBuilder: (context, autoController, focusNode, onFieldSubmitted) {
                              if (autoController.text != _studentsControllers[index].text) {
                                autoController.text = _studentsControllers[index].text;
                              }
                              autoController.addListener(() => _studentsControllers[index].text = autoController.text);
                              return TextFormField(
                                controller: autoController, focusNode: focusNode,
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
                            onSelected: (selection) => _studentsControllers[index].text = selection,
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