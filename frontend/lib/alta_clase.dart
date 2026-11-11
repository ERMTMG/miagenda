import 'package:flutter/material.dart';
import 'api/arasaac_service.dart';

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

  // Controlador para el Nombre de la clase
  final TextEditingController _nameController = TextEditingController();

  // Controlador para el ID del pictograma
  final TextEditingController _pictogramIdController = TextEditingController();

  // Estado para visualizar la vista previa de la imagen de ARASAAC
  String? _pictogramPreviewUrl;

  // Listas dinámicas para Profesores y Alumnos
  final List<TextEditingController> _teachersControllers = [TextEditingController()];
  final List<TextEditingController> _studentsControllers = [TextEditingController()];

  @override
  void initState() {
    super.initState();
    // Escuchar los cambios en el ID del pictograma para actualizar la imagen en tiempo real
    _pictogramIdController.addListener(_onPictogramIdChanged);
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
    for (var c in _teachersControllers) {
      c.dispose();
    }
    for (var c in _studentsControllers) {
      c.dispose();
    }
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

              setModalState(() {
                isLoading = true;
              });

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
                      const Expanded(
                        child: Center(child: CircularProgressIndicator(color: ICON_COLORS)),
                      )
                    else if (searchResults.isEmpty)
                      const Expanded(
                        child: Center(
                          child: Text('Escribe una palabra y pulsa buscar', style: TextStyle(color: Colors.grey)),
                        ),
                      )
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

  void _saveClass() async {
    if (_formKey.currentState!.validate()) {
      final String className = _nameController.text.trim();
      final List<String> teachers = _teachersControllers.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList();
      final List<String> students = _studentsControllers.map((c) => c.text.trim()).where((t) => t.isNotEmpty).toList();

      final Map<String, dynamic> classData = {
        'name': className,
        'pictogramId': _pictogramIdController.text.trim(),
        'teachers': teachers,
        'students': students,
      };

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Clase "$className" guardada correctamente'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, classData);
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

                // Título
                const Text(
                  'Dar de alta clase',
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
                  (value == null || value.trim().isEmpty) ? 'Por favor, introduce el nombre' : null,
                ),
                const SizedBox(height: 20),

                // Recuadro visual para la imagen + Campo de texto Pictograma ID a la derecha
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Recuadro dinámico para previsualizar el pictograma de ARASAAC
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
                          child: Icon(
                            Icons.image_outlined,
                            size: 48,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),

                    // Campo de texto para el Pictograma ID con botón de búsqueda por catálogo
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
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Bloque: Profesores
                _buildDynamicListSection(
                  title: 'Profesores',
                  controllers: _teachersControllers,
                  onAdd: _addTeacherField,
                  onRemove: _removeTeacherField,
                ),
                const SizedBox(height: 20),

                // Bloque: Alumnos
                _buildDynamicListSection(
                  title: 'Alumnos',
                  controllers: _studentsControllers,
                  onAdd: _addStudentField,
                  onRemove: _removeStudentField,
                ),
                const SizedBox(height: 24),

                // Botón Terminado
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton(
                    onPressed: _saveClass,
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

      // Botón flotante Volver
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

  Widget _buildDynamicListSection({
    required String title,
    required List<TextEditingController> controllers,
    required VoidCallback onAdd,
    required Function(int) onRemove,
  }) {
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: Colors.black),
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(25),
          ),
          child: Column(
            children: [
              ...List.generate(controllers.length, (index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: TextFormField(
                    controller: controllers[index],
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey[400],
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.black54, size: 20),
                        onPressed: () => onRemove(index),
                      ),
                    ),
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
        ),
      ],
    );
  }
}