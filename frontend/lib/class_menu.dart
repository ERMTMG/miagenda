import 'package:flutter/material.dart';

//En el documento de accesibilidad los colores no estan en rgb sino en paleta sikkens (o como se llame lo de la pintura)
const ICON_COLORS = Color.fromRGBO(168, 101, 140,1.0); //lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);


class ClassesMenu extends StatefulWidget {
  const ClassesMenu({super.key});

  @override
  State<ClassesMenu> createState() => _ClassesMenuState();
}

class _ClassesMenuState extends State<ClassesMenu> {
  // LISTA DE CLASES MOSTRADAS (HARDCODEADAS HASTA QUE ESTÉ LA API)
  final List _classes = [
    {'name': 'Matemáticas I'},
    {'name': 'Programación Flutter'},
    {'name': 'Bases de Datos'},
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
                // BOTÓN AÑADIR CLASE (ALINEADO A LA IZQUIERDA)
                Align(
                  alignment: Alignment.centerLeft,
                  child: ElevatedButton.icon(
                    onPressed: null, // Null hasta implementar la API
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
                            leading: CircleAvatar(
                              backgroundColor: ICON_COLORS,
                              child: Icon(
                                Icons.class_,
                                color: Color.fromRGBO(5,24,33,1.0)
                              ),
                            ),
                            title: Text(
                              // CAMBIO AQUÍ: en vez de singleClass['name']!
                              singleClass['name']?.toString() ?? 'Sin nombre',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),

                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.edit, color: Colors.blue),
                                  onPressed: () {},
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.red),
                                  onPressed: () {},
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
