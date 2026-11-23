import 'dart:convert';
import 'package:flutter/material.dart';
import '../components/app_colors.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../task/alta_tarea.dart';

class SelectedStudentProfilePage extends StatelessWidget {
  final Map<String, dynamic> userData;
  final VoidCallback? onAccessibilityTap;

  const SelectedStudentProfilePage({
    super.key,
    required this.userData,
    this.onAccessibilityTap,
  });

  @override
  Widget build(BuildContext context) {
    final String? userName = userData['name']?.toString();
    final String? userImageBase64 = userData['imageBinary']?.toString();
    final bool hasCustomImage =
        userImageBase64 != null && userImageBase64.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: const SeluvisAppBar(
        title: 'Perfil',
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          child: Column(
            children: [
              const SizedBox(height: 16),

              // 1. FILA SUPERIOR: Avatar placeholder / foto del alumno + Píldora "Nombre de usuario"
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 105,
                    height: 105,
                    child: hasCustomImage
                        ? CircleAvatar(
                      radius: 50,
                      backgroundColor: AppColors.softLilacPill,
                      backgroundImage:
                      MemoryImage(base64Decode(userImageBase64)),
                    )
                        : const Icon(
                      Icons.account_circle_outlined,
                      size: 105,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Container(
                      height: 62,
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      decoration: BoxDecoration(
                        color: AppColors.softLilacPill,
                        borderRadius: BorderRadius.circular(31),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        (userName != null && userName.trim().isNotEmpty)
                            ? userName
                            : 'Nombre de usuario',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w400,
                          color: Colors.black,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 28),

              // 2. TARJETA DE ACCESO A CONFIGURACIÓN DE ACCESIBILIDAD
              InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: onAccessibilityTap ??
                        () {
                      // TODO: Conectar con la pantalla de configuración de accesibilidad
                    },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 18,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softLilacPill,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black, width: 2.2),
                        ),
                        padding: const EdgeInsets.all(3),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.black, width: 2.0),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.accessibility_new_rounded,
                              size: 46,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 22),
                      const Expanded(
                        child: Text(
                          'Acceso a configuracion\nde accesibilidad',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w400,
                            color: Colors.black,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const Spacer(),

              // 3. BOTÓN INFERIOR "Añadir tarea"
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AddTaskPage(),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.add_circle,
                      color: Colors.white,
                      size: 26,
                    ),
                    label: const Text(
                      'Añadir tarea',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w400,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryLilac,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(27),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // 4. BOTÓN "Volver" ABAJO A LA IZQUIERDA
              const Align(
                alignment: Alignment.centerLeft,
                child: StandardBackButton(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}