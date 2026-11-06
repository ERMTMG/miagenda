import 'package:flutter/material.dart';
import 'AltaUsuario.dart';

//En el documento de accesibilidad los colores no estan en rgb sino en paleta sikkens (o como se llame lo de la pintura)
const ICON_COLORS = Color.fromRGBO(168, 101, 140,1.0); //lila (y7.27.43)
const BACKGROUND_COLORS = Color.fromRGBO(232, 227, 224, 1.0);

class UsersMenu extends StatefulWidget {
  const UsersMenu({super.key});

  @override
  State<UsersMenu> createState() => _UsersMenuState();
}

class _UsersMenuState extends State<UsersMenu> {
  //LISTA DE USUARIOS MOSTRADOS (VALORES HARDCODEADOS PROVISIONALES HASTA QUE ESTE LA API)
  final List _users = [
  {'name': 'Juan Pérez', 'email': 'juan@example.com'},
  {'name': 'María López', 'email': 'maria@example.com'},
  {'name': 'Carlos Ruiz', 'email': 'carlos@example.com'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('Usuarios'),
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

              //BOTON ALTA USUARIO (EL ALIGN ES PARA QUE ESTE A LA IZQ)
              Align(
                  alignment: Alignment.centerLeft,
                  child: ElevatedButton.icon(
                onPressed: () async {
                  //NAVIGATOR A
                  final newUser = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const AddUserPage(), // Usa el nombre de la clase de AltaUsuario
                    ),
                  );

                  //CUANDO HAYA UN USUARIO NUEVO SE AÑADE
                  if (newUser != null) {
                    setState(() {
                      _users.add(newUser);
                    });
                  }
                },
                icon: const Icon(Icons.person_add),
                label: const Text('Dar alta usuario'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              )),

              const SizedBox(height: 16),

              //TARJETA CON LA LISTA DE USUARIOS
              Expanded(
                child: Card(
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: ListView.separated(
                      itemCount: _users.length,
                      separatorBuilder: (context, index) => const Divider(),
                      itemBuilder: (context, index) {
                        final user = _users[index];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.deepPurple.shade100,
                            child: Icon(
                              Icons.person,
                              color: Colors.deepPurple.shade700,
                            ),
                          ),
                          title: Text(
                            user['name']!,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(user['email']!),
                          //MODIFICAR Y DAR DE BAJA
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blue),
                                onPressed: () {
                                  // EDITAR (NO IMPLEMENTADO HASTA API)
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () {
                                  // BORRAR (NO IMPLEMENTADO HASTA API)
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

      // 3. Botón de Volver abajo a la derecha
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