import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../components/custom_app_bar.dart';
import '../components/user_accesibility_info.dart';

class ViewCreatedStudentTaskPage extends StatelessWidget {
  final Map<String, dynamic> taskData;

  const ViewCreatedStudentTaskPage({
    super.key,
    this.taskData = const {
      'title': 'Dibujar',
      'timeRange': '9:30-10:00',
      'pictogramId': 2368,
    },
  });

  String _resolveTitle() {
    final raw =
        taskData['title'] ?? taskData['name'] ?? taskData['taskName'];
    if (raw != null && raw.toString().trim().isNotEmpty) {
      return raw.toString().trim();
    }
    return 'Dibujar';
  }

  String _resolveTimeRange() {
    final direct = taskData['timeRange'] ?? taskData['schedule'];
    if (direct != null && direct.toString().trim().isNotEmpty) {
      return direct.toString().trim();
    }
    final start = taskData['startTime']?.toString().trim();
    final end = taskData['endTime']?.toString().trim();
    if (start != null && start.isNotEmpty && end != null && end.isNotEmpty) {
      return '$start-$end';
    }
    return '9:30-10:00';
  }

  String? _resolvePictogramUrl() {
    final directUrl = taskData['pictogramUrl'] ??
        taskData['imageUrl'] ??
        taskData['pictoUrl'];
    if (directUrl != null && directUrl.toString().trim().isNotEmpty) {
      return directUrl.toString().trim();
    }
    final pictoId = taskData['pictogramId'] ?? taskData['arasaacId'];
    if (pictoId != null && pictoId.toString().trim().isNotEmpty) {
      return 'https://static.arasaac.org/pictograms/$pictoId/${pictoId}_300.png';
    }
    return null;
  }

  Uint8List? _resolveCustomBytes() {
    final raw = taskData['imageBinary'] ?? taskData['customImage'];
    if (raw is Uint8List) return raw;
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final clean = (raw.contains(',') ? raw.split(',').last : raw).trim();
        return base64Decode(base64.normalize(clean));
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final UserAccessibilityInfo accessibilityInfo = UserAccessibilityInfo();
    final String title = _resolveTitle();
    final String timeRange = _resolveTimeRange();
    final String? pictoUrl = _resolvePictogramUrl();
    final Uint8List? customBytes = _resolveCustomBytes();

    return ListenableBuilder(
      listenable: accessibilityInfo,
      builder: (context, _) {
        final Color bgColor = accessibilityInfo.backgroundColor;
        final Color textCol = accessibilityInfo.textColor;
        final Color primary = accessibilityInfo.primaryColor;
        final Color primaryFg =
        ThemeData.estimateBrightnessForColor(primary) == Brightness.dark
            ? Colors.white
            : Colors.black;
        final double btnScale = accessibilityInfo.buttonScale.clamp(0.85, 1.25);
        final double fScale = accessibilityInfo.fontScale;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: const SeluvisAppBar(
            title: 'Vista de tarea',
            showProfileIcon: true,
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding:
              const EdgeInsets.symmetric(horizontal: 22.0, vertical: 14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. FILA SUPERIOR: Botón circular atrás + Título de la tarea
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          width: 52 * btnScale,
                          height: 52 * btnScale,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: textCol,
                              width: 2.8,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.refresh_rounded,
                              size: 32 * btnScale,
                              color: textCol,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 40.0),
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 32 * fScale,
                              fontWeight: FontWeight.w400,
                              color: textCol,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 10),

                  // 2. PICTOGRAMA CENTRAL
                  Center(
                    child: SizedBox(
                      width: 145,
                      height: 130,
                      child: customBytes != null
                          ? Image.memory(customBytes, fit: BoxFit.contain)
                          : pictoUrl != null
                          ? Image.network(
                        pictoUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.draw_outlined,
                          size: 96,
                          color: textCol,
                        ),
                      )
                          : Icon(
                        Icons.draw_outlined,
                        size: 96,
                        color: textCol,
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // 3. FRANJA HORARIA CON RELOJ
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.access_time_outlined,
                        size: 34,
                        color: textCol,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        timeRange,
                        style: TextStyle(
                          fontSize: 25 * fScale,
                          fontWeight: FontWeight.w400,
                          color: textCol,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 36),

                  // 4. BLOQUE CENTRAL DE 3 PÍLDORAS DE ACCIÓN
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Botón 1: Marcar como completada
                        _buildActionPill(
                          label: 'Marcar como completada',
                          backgroundColor: primary,
                          textColor: primaryFg,
                          height: 48 * btnScale,
                          fontSize: 21 * fScale,
                          onTap: () {
                            // Navigator.push(context, MaterialPageRoute(builder: (context) => const NombreDeClase()));
                          },
                        ),

                        const SizedBox(height: 16),

                        // Botón 2: Modificar tarea
                        _buildActionPill(
                          label: 'Modificar tarea',
                          backgroundColor: primary,
                          textColor: primaryFg,
                          height: 48 * btnScale,
                          fontSize: 21 * fScale,
                          leadingIcon: Icons.edit,
                          onTap: () {
                            // Navigator.push(context, MaterialPageRoute(builder: (context) => const NombreDeClase()));
                          },
                        ),

                        const SizedBox(height: 16),

                        // Botón 3: Eliminar tarea
                        _buildActionPill(
                          label: 'Eliminar tarea',
                          backgroundColor: primary,
                          textColor: primaryFg,
                          height: 48 * btnScale,
                          fontSize: 21 * fScale,
                          leadingIcon: Icons.delete_outline,
                          onTap: () {
                            // Navigator.push(context, MaterialPageRoute(builder: (context) => const NombreDeClase()));
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 68),

                  // 5. BOTÓN INFERIOR: "No puedo hacer esta tarea"
                  _buildActionPill(
                    label: 'No puedo hacer esta tarea',
                    backgroundColor: primary,
                    textColor: primaryFg,
                    height: 50 * btnScale,
                    fontSize: 21 * fScale,
                    onTap: () {
                      // Navigator.push(context, MaterialPageRoute(builder: (context) => const NombreDeClase()));
                    },
                  ),

                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),

          // 6. PIE DE PÁGINA COPYRIGHT
          bottomNavigationBar: Container(
            color: accessibilityInfo.cardColor,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Icon(Icons.copyright, size: 14, color: textCol),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Copyright Seluvis, 2026',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: textCol, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionPill({
    required String label,
    required Color backgroundColor,
    required Color textColor,
    required double height,
    required double fontSize,
    IconData? leadingIcon,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: height,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: textColor,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        child: Row(
          children: [
            if (leadingIcon != null)
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.black, width: 1.8),
                ),
                alignment: Alignment.center,
                child: Icon(
                  leadingIcon,
                  size: 20,
                  color: Colors.black,
                ),
              )
            else
              const SizedBox(width: 14),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w400,
                    color: textColor,
                  ),
                ),
              ),
            ),
            if (leadingIcon != null) const SizedBox(width: 24),
          ],
        ),
      ),
    );
  }
}