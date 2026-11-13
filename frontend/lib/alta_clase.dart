import 'package:flutter/material.dart';
import 'api/arasaac_service.dart';
import 'api/class_service.dart'; // Asegúrate de importar tu servicio
import 'api/admin_service.dart';

// Colores Sikkens
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); // lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class AddClassPage extends StatefulWidget {
  const AddClassPage({super.key});

  @override
  State<AddClassPage> createState() => _AddClassPageState();
}

class _AddClassPageState extends State<AddClassPage> {
  final _formKey = GlobalKey<FormState>();

  // Controladores que coinciden con la API
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _pictogramIdController = TextEditingController();
  final TextEditingController _classGradeController = TextEditingController(); // Nuevo campo

  // Estado para visualizar la vista previa de la imagen de ARASAAC
  String? _pictogramPreviewUrl;

  // Controladores de los campos
  final List<TextEditingController> _teachersControllers = [TextEditingController()];
  final List<TextEditingController> _studentsControllers = [TextEditingController()];

  // Listas de usuarios disponibles para el Autocomplete
  List<dynamic> _profesoresDisponibles = [];
  List<dynamic> _alumnosDisponibles = [];

  @override
  void initState() {
    super.initState();
    _pictogramIdController.addListener(_onPictogramIdChanged);
    _cargarUsuarios();
  }

  Future<void> _cargarUsuarios() async {
    // Importa y usa tu AdminService para sacar todos los usuarios
    final todosLosUsuarios = await AdminService().obtenerUsuarios();
    setState(() {
      _profesoresDisponibles = todosLosUsuarios.where((u) => u['role'] == 'professional').toList();
      _alumnosDisponibles = todosLosUsuarios.where((u) => u['role'] == 'student').toList();
    });
  }

  void _onPictogramIdChanged() {
    final text = _pictogramIdController.text.trim();
    final id = int.tryParse(text);
    if (id != null) {
      setState(() {
        _pictogramPreviewUrl = 'https://api.arasaac.org/v1/pictograms/$id?download=false';
      });
    } else {
      setState(() {
        _pictogramPreviewUrl = null;
      });
    }
  }

  @override
  void dispose() {
    _pictogramIdController.removeListener(_onPictogramIdChanged);
    _nameController.dispose();
    _pictogramIdController.dispose();
    _classGradeController.dispose();
    super.dispose();
  }

  // Muestra el Modal para buscar pictogramas usando ArasaacService
  void _showPictogramSearchDialog() {
    final TextEditingController searchController = TextEditingController();
    List<ArasaacPictogram> searchResults = [];
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> performSearch() async {
              final query = searchController.text.trim();
              if (query.isEmpty) return;

              setModalState(() => isLoading = true);
              final results = await ArasaacService().searchPictograms(query);
              setModalState(() {
                searchResults = results;
                isLoading = false;
              });
            }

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
                              hintText: 'Ej: colegio, dibujo...',
                              filled: true,
                              fillColor: Colors.grey[200],
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(20),
                                borderSide: BorderSide.none,
                              ),
                            ),
                            onFieldSubmitted: (_) => performSearch(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(Icons.search, color: ICON_COLORS, size: 30),
                          onPressed: performSearch,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (isLoading)
                      const Expanded(child: Center(child: CircularProgressIndicator(color: ICON_COLORS)))
                    else if (searchResults.isEmpty)
                      const Expanded(child: Center(child: Text('Escribe una palabra y pulsa buscar', style: TextStyle(color: Colors.grey))))
                    else
                      Expanded(
                        child: GridView.builder(
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                          itemCount: searchResults.length,
                          itemBuilder: (context, index) {
                            final picto = searchResults[index];
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _pictogramIdController.text = picto.id.toString();
                                });
                                Navigator.pop(context);
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.grey[200],
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.grey[400]!),
                                ),
                                padding: const EdgeInsets.all(4),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Image.network(
                                        picto.imageUrl,
                                        fit: BoxFit.contain,
                                        errorBuilder: (context, error, stackTrace) =>
                                        const Icon(Icons.broken_image, color: Colors.grey),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      picto.keyword,
                                      style: const TextStyle(fontSize: 10),
                                      overflow: TextOverflow.ellipsis,
                                    ),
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
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar', style: TextStyle(color: Colors.black)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _saveClass() async {
    if (_formKey.currentState!.validate()) {
      final String className = _nameController.text.trim();
      final String pictoId = _pictogramIdController.text.trim();
      final String grade = _classGradeController.text.trim();

      final navigator = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);

      messenger.showSnackBar(const SnackBar(content: Text('Guardando clase...')));

      // 1. Crear la clase base (el backend solo espera className, pictogramId, classGrade)
      final Map<String, dynamic> classData = {
        'className': className,
        'pictogramId': pictoId,
        'classGrade': grade.isEmpty ? null : grade,
      };

      final bool claseCreada = await ClassService().createClass(classData);

      if (!mounted) return;

      if (claseCreada) {
        // 2. Si se ha creado, recopilamos los IDs de profesores y alumnos
        List<int> miembrosAAnadir = [];

        // Extraer IDs de Profesores
        for (var controller in _teachersControllers) {
          final nombreInput = controller.text.trim().toLowerCase();
          if (nombreInput.isNotEmpty) {
            final match = _profesoresDisponibles.firstWhere((e) => (e['name'] ?? '').toString().toLowerCase() == nombreInput, orElse: () => null);
            if (match != null) miembrosAAnadir.add(match['id']);
          }
        }

        // Extraer IDs de Alumnos
        for (var controller in _studentsControllers) {
          final nombreInput = controller.text.trim().toLowerCase();
          if (nombreInput.isNotEmpty) {
            final match = _alumnosDisponibles.firstWhere((e) => (e['name'] ?? '').toString().toLowerCase() == nombreInput, orElse: () => null);
            if (match != null) miembrosAAnadir.add(match['id']);
          }
        }

        // 3. Llamamos al nuevo endpoint de la API para cada miembro
        for (int userId in miembrosAAnadir) {
          await ClassService().anadirMiembroClase(className, userId);
        }

        messenger.showSnackBar(SnackBar(content: Text('Clase "$className" creada con miembros'), backgroundColor: Colors.green));
        navigator.pop(true);
      } else {
        messenger.showSnackBar(const SnackBar(content: Text('Error al crear la clase'), backgroundColor: Colors.red));
      }
    }
  }

  // Métodos para profesores
  void _addTeacherField() {
    setState(() {
      _teachersControllers.add(TextEditingController());
    });
  }

  void _removeTeacherField(int index) {
    if (_teachersControllers.length > 1) {
      setState(() {
        _teachersControllers[index].dispose();
        _teachersControllers.removeAt(index);
      });
    }
  }

  // Métodos para alumnos
  void _addStudentField() {
    setState(() {
      _studentsControllers.add(TextEditingController());
    });
  }

  void _removeStudentField(int index) {
    if (_studentsControllers.length > 1) {
      setState(() {
        _studentsControllers[index].dispose();
        _studentsControllers.removeAt(index);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leadingWidth: 90,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12.0, top: 6.0, bottom: 6.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const CircleAvatar(
              backgroundColor: ICON_COLORS,
              child: Text('Logo', style: TextStyle(color: Colors.white, fontSize: 10)),
            ),
          ),
        ),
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
                  'Dar de alta clase',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 20),

                // Campo: Nombre de la Clase
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    hintText: 'Nombre de la clase',
                    filled: true,
                    fillColor: Colors.grey[300],
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'Por favor, introduce el nombre' : null,
                ),
                const SizedBox(height: 20),

                // Campo: Curso / Grado (classGrade)
                TextFormField(
                  controller: _classGradeController,
                  decoration: InputDecoration(
                    hintText: 'Curso / Grado (Opcional)',
                    filled: true,
                    fillColor: Colors.grey[300],
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Selector de Pictograma
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: _showPictogramSearchDialog,
                      child: Container(
                        width: 100,
                        height: 90,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey[400]!),
                        ),
                        child: _pictogramPreviewUrl != null
                            ? Padding(
                          padding: const EdgeInsets.all(6.0),
                          child: Image.network(
                            _pictogramPreviewUrl!,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) => const Center(
                              child: Icon(Icons.broken_image_outlined, size: 40, color: Colors.grey),
                            ),
                          ),
                        )
                            : const Center(
                          child: Icon(Icons.image_outlined, size: 48, color: Colors.grey),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _pictogramIdController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: 'Pictograma ID',
                          labelText: 'Pictograma ID',
                          filled: true,
                          fillColor: Colors.grey[300],
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none,
                          ),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.search, color: ICON_COLORS),
                            onPressed: _showPictogramSearchDialog,
                            tooltip: 'Buscar en ARASAAC',
                          ),
                        ),
                        validator: (value) =>
                        (value == null || value.trim().isEmpty) ? 'Selecciona un pictograma' : null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Bloque Profesores (Igual que AltaUsuario)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Profesores de la clase',
                        style: TextStyle(fontSize: 14, color: Colors.black),
                      ),
                      const SizedBox(height: 12),
                      ...List.generate(_teachersControllers.length, (index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Autocomplete<String>(
                            optionsBuilder: (TextEditingValue textEditingValue) {
                              if (textEditingValue.text.isEmpty) {
                                return const Iterable<String>.empty();
                              }
                              final busqueda = textEditingValue.text.toLowerCase();
                              return _profesoresDisponibles
                                  .map((e) => (e['name'] ?? '').toString())
                                  .where((nombre) => nombre.toLowerCase().contains(busqueda));
                            },
                            fieldViewBuilder: (context, autoController, focusNode, onFieldSubmitted) {
                              autoController.addListener(() {
                                _teachersControllers[index].text = autoController.text;
                              });
                              return TextFormField(
                                controller: autoController,
                                focusNode: focusNode,
                                decoration: InputDecoration(
                                  hintText: 'Escribe el nombre del profesor...',
                                  filled: true,
                                  fillColor: Colors.grey[400],
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(20),
                                    borderSide: BorderSide.none,
                                  ),
                                  suffixIcon: IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.black54, size: 20),
                                    onPressed: () => _removeTeacherField(index), // Asegúrate de tener este método arriba
                                  ),
                                ),
                              );
                            },
                            onSelected: (String selection) {
                              _teachersControllers[index].text = selection;
                            },
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: _addTeacherField, // Asegúrate de tener este método arriba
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
                ),
                const SizedBox(height: 20),

                // Bloque Alumnos (Igual que AltaUsuario)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(25),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Alumnos de la clase',
                        style: TextStyle(fontSize: 14, color: Colors.black),
                      ),
                      const SizedBox(height: 12),
                      ...List.generate(_studentsControllers.length, (index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Autocomplete<String>(
                            optionsBuilder: (TextEditingValue textEditingValue) {
                              if (textEditingValue.text.isEmpty) {
                                return const Iterable<String>.empty();
                              }
                              final busqueda = textEditingValue.text.toLowerCase();
                              return _alumnosDisponibles
                                  .map((e) => (e['name'] ?? '').toString())
                                  .where((nombre) => nombre.toLowerCase().contains(busqueda));
                            },
                            fieldViewBuilder: (context, autoController, focusNode, onFieldSubmitted) {
                              autoController.addListener(() {
                                _studentsControllers[index].text = autoController.text;
                              });
                              return TextFormField(
                                controller: autoController,
                                focusNode: focusNode,
                                decoration: InputDecoration(
                                  hintText: 'Escribe el nombre del alumno...',
                                  filled: true,
                                  fillColor: Colors.grey[400],
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(20),
                                    borderSide: BorderSide.none,
                                  ),
                                  suffixIcon: IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.black54, size: 20),
                                    onPressed: () => _removeStudentField(index), // Asegúrate de tener este método arriba
                                  ),
                                ),
                              );
                            },
                            onSelected: (String selection) {
                              _studentsControllers[index].text = selection;
                            },
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: _addStudentField, // Asegúrate de tener este método arriba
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
                ),

                const SizedBox(height: 24),

                // Botón Guardar
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: _saveClass,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[300],
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      elevation: 0,
                    ),
                    child: const Text('Terminado', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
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