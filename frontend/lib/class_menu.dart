import 'package:flutter/material.dart';
import 'alta_clase.dart';
import 'modificar_clase.dart';

//En el documento de accesibilidad los colores no estan en rgb sino en paleta sikkens (o como se llame lo de la pintura)
const ICON_COLORS = Color.fromRGBO(168, 101, 140, 1.0); //lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class ClassesMenu extends StatefulWidget {
  const ClassesMenu({super.key});

  @override
  State<ClassesMenu> createState() => _ClassesMenuState();
}

class _ClassesMenuState extends State<ClassesMenu> {
  // LISTA DE CLASES MOSTRADAS (HARDCODEADAS HASTA QUE ESTÉ LA API)
  final List _classes = [
    {'name': 'Matemáticas I', 'classroom': 'Aula 101', 'teacher': 'Carlos Gómez'},
    {'name': 'Programación Flutter', 'classroom': 'Taller Informática', 'teacher': 'Ana Martínez'},
    {'name': 'Bases de Datos', 'classroom': 'Aula 204', 'teacher': 'David López'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Clases'),
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        //Añadir imagen logo
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: Image.asset(
            'imgs/seluvis.png',
            fit: BoxFit.fill,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // BOTÓN AÑADIR CLASE (ALINEADO A LA IZQUIERDA CON NAVEGACIÓN A AddClassPage)
              Align(
                alignment: Alignment.centerLeft,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final newClass = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const AddClassPage(),
                      ),
                    );

                    if (newClass != null) {
                      setState(() {
                        _classes.add(newClass);
                      });
                    }
                  },
                  icon: const Icon(Icons.add_location_alt_outlined),
                  label: const Text('Añadir clase'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // TARJETA CON LA LISTA DE CLASES
              Expanded(
                child: Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: ListView.separated(
                      itemCount: _classes.length,
                      separatorBuilder: (context, index) => const Divider(),
                      itemBuilder: (context, index) {
                        final singleClass = _classes[index];
                        return ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: ICON_COLORS,
                            child: Icon(
                              Icons.class_,
                              color: Color.fromRGBO(5, 24, 33, 1.0),
                            ),
                          ),
                          title: Text(
                            singleClass['name']?.toString() ?? 'Sin nombre',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Aula: ${singleClass['classroom'] ?? 'No asignada'}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blue),
                                onPressed: () async {
                                  final updatedClass = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => EditClassPage(classData: singleClass),
                                    ),
                                  );

                                  if (updatedClass != null) {
                                    setState(() {
                                      _classes[index] = updatedClass;
                                    });
                                  }
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () {
                                  setState(() {
                                    _classes.removeAt(index);
                                  });
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),

      // BOTÓN DE VOLVER ABAJO A LA DERECHA
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.pop(context); // Vuelve al admin_menu.dart
        },
        backgroundColor: ICON_COLORS,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.arrow_back),
        label: const Text('Volver'),
      ),
    );
  }
}