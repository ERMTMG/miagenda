import 'dart:convert';
import 'package:flutter/material.dart';
import '../api/professional_manager.dart';
import '../components/custom_app_bar.dart';
import '../components/back_buttons.dart';
import '../components/logout_button.dart';
import '../components/user_accesibility_info.dart';
import '../task/alta_tarea.dart';
import './button_size.dart';
import '../students/view_schedule_daily.dart';
import '../task/task_pool.dart';
import '../professional/statistic_menu.dart';

class ProfilePage extends StatefulWidget {
  final Map<String, dynamic> userData;
  final bool? isCurrentUser;
  final VoidCallback? onPersonalizationTap;
  final VoidCallback? onScheduleAndTasksTap;
  final VoidCallback? onViewScheduleTap;
  final VoidCallback? onStatisticsTap;
  final VoidCallback? onChangePasswordTap;

  const ProfilePage({
    super.key,
    this.userData = const {},
    this.isCurrentUser,
    this.onPersonalizationTap,
    this.onScheduleAndTasksTap,
    this.onViewScheduleTap,
    this.onStatisticsTap,
    this.onChangePasswordTap,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final UserAccessibilityInfo _accessibility = UserAccessibilityInfo();
  final ProfessionalManager _professionalManager = ProfessionalManager();

  late Map<String, dynamic> _profileMap;
  late bool _isOwnProfile;
  bool _isLoading = false;

  static const Color _viewStatsLightColor = Color(0xFFCBBCC6);

  static const Map<String, String> _nombresRoles = {
    'student': 'Alumno',
    'professional': 'Profesional',
    'family-tutor': 'Tutor Familiar',
    'administrator': 'Administrador',
  };

  @override
  void initState() {
    super.initState();
    _profileMap = Map<String, dynamic>.from(widget.userData);
    _isOwnProfile = widget.isCurrentUser ?? _profileMap.isEmpty;

    if (_isOwnProfile) {
      _loadOwnProfile();
    } else if (!_professionalManager.hasProfile) {
      _loadViewerRole();
    }
  }

  Future<void> _loadViewerRole() async {
    await _professionalManager.getProfile();
    if (mounted) setState(() {});
  }

  Future<void> _loadOwnProfile() async {
    setState(() => _isLoading = true);

    final Map<String, dynamic> loaded = await _professionalManager.getProfile();
    if (!mounted) return;

    setState(() {
      if (loaded.isNotEmpty) {
        _profileMap = {
          ..._profileMap,
          ...loaded,
        };
      }
      _isLoading = false;
    });
  }

  String _formatDietaryRestrictions(dynamic raw) {
    if (raw is List) {
      final items = raw
          .map((e) => e.toString().trim())
          .where((s) => s.isNotEmpty)
          .toList();
      if (items.isEmpty) return 'Ninguna';
      return items.join(', ');
    }
    if (raw != null && raw.toString().trim().isNotEmpty) {
      return raw.toString().trim();
    }
    return 'Ninguna';
  }

  bool _hasAutonomyPermission(dynamic raw) {
    if (raw is bool) return raw;
    if (raw is num) return raw == 1;
    if (raw is Map &&
        raw['data'] is List &&
        (raw['data'] as List).isNotEmpty) {
      return (raw['data'] as List).first == 1;
    }
    return false;
  }

  void _onViewStatisticsTap(int? targetUserId, String fullName) {
    if (widget.onStatisticsTap != null) {
      widget.onStatisticsTap!();
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StatisticsPage(
          studentId: targetUserId,
          studentName: fullName,
        ),
      ),
    );
  }

  Future<void> _onChangePasswordPressed() async {
    if (widget.onChangePasswordTap != null) {
      widget.onChangePasswordTap!();
      return;
    }

    final TextEditingController currentController = TextEditingController();
    final TextEditingController newController = TextEditingController();
    final TextEditingController confirmController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cambiar contraseña'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: currentController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Contraseña actual',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: newController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Nueva contraseña',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: confirmController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Repetir nueva contraseña',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                final String newPass = newController.text.trim();
                final String confirmPass = confirmController.text.trim();
                if (newPass.isEmpty || newPass != confirmPass) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Revisa que la nueva contraseña coincida y no esté vacía',
                      ),
                    ),
                  );
                  return;
                }
                Navigator.of(dialogContext).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Contraseña actualizada'),
                  ),
                );
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );

    currentController.dispose();
    newController.dispose();
    confirmController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String rawName =
    (_profileMap['name'] ?? _profileMap['username'] ?? '').toString().trim();
    final String fullName = rawName.isNotEmpty
        ? rawName
        : (_isOwnProfile ? 'Usuario' : 'Alumno');
    final String firstName = fullName.split(' ').first;
    final String accountUsername = (_profileMap['username'] ??
        _profileMap['login'] ??
        _profileMap['name'] ??
        fullName)
        .toString()
        .trim();
    final int? targetUserId = int.tryParse(
      (_profileMap['id'] ?? _profileMap['userId'] ?? '').toString(),
    );
    final String roleKey = _profileMap['role']?.toString() ??
        (_isOwnProfile ? 'professional' : 'student');
    final bool hasAutonomy =
    _hasAutonomyPermission(_profileMap['autonomyPermission']);
    final String viewerRole =
        _professionalManager.profileData['role']?.toString() ?? '';

    final bool showPersonalizationButton = _isOwnProfile
        ? (roleKey != 'student' || hasAutonomy)
        : (viewerRole == 'professional' &&
        roleKey == 'student' &&
        !hasAutonomy &&
        targetUserId != null);
    final String roleLabel = (_nombresRoles[roleKey] ?? roleKey).toString();
    final String dietaryRestrictions =
    _formatDietaryRestrictions(_profileMap['dietaryRestrictions']);
    final String? userImageBase64 =
    (_profileMap['imageBinary'] ?? _profileMap['imgBlob'])?.toString();
    final bool hasCustomImage =
        userImageBase64 != null && userImageBase64.trim().isNotEmpty;

    return ListenableBuilder(
      listenable: _accessibility,
      builder: (context, _) {
        final Color bgColor = _accessibility.backgroundColor;
        final Color textCol = _accessibility.textColor;
        final Color primary = _accessibility.primaryColor;
        final Color cardBg = _accessibility.cardColor;
        final Color pillBg = _accessibility.isDarkMode
            ? Color.alphaBlend(primary.withValues(alpha: 0.22), cardBg)
            : _accessibility.softPillColor;
        final Color statsPillBg = _accessibility.isDarkMode
            ? Color.alphaBlend(primary.withValues(alpha: 0.24), cardBg)
            : _viewStatsLightColor;
        final Color statsTextColor =
        _accessibility.isDarkMode ? textCol : Colors.black;
        final Color rowWhiteBg =
        _accessibility.isDarkMode ? bgColor : Colors.white;
        final double btnScale = _accessibility.buttonScale.clamp(0.85, 1.25);
        final double fScale = _accessibility.fontScale;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: SeluvisAppBar(
            title: 'Perfil de $firstName',
          ),
          body: SafeArea(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22.0,
                      vertical: 14.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 8),

                        // 1. AVATAR + NOMBRE Y PÍLDORA DE ROL
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 96,
                              height: 96,
                              child: hasCustomImage
                                  ? CircleAvatar(
                                radius: 46,
                                backgroundColor: pillBg,
                                backgroundImage: MemoryImage(
                                  base64Decode(userImageBase64),
                                ),
                              )
                                  : Icon(
                                Icons.account_circle_outlined,
                                size: 96,
                                color: textCol,
                              ),
                            ),
                            const SizedBox(width: 18),
                            Flexible(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    firstName,
                                    style: TextStyle(
                                      fontSize: 28 * fScale,
                                      fontWeight: FontWeight.w400,
                                      color: textCol,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 22,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: pillBg,
                                      borderRadius:
                                      BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      roleLabel,
                                      style: TextStyle(
                                        fontSize: 15 * fScale,
                                        fontWeight: FontWeight.w400,
                                        color: textCol,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),

                        // MENÚ DATOS DE LA CUENTA (en perfil propio)
                        if (_isOwnProfile) ...[
                          _buildNestedSectionCard(
                            title: 'Datos de la cuenta',
                            headerColor: pillBg,
                            bodyColor: cardBg,
                            textColor: textCol,
                            fontScale: fScale,
                            child: Column(
                              children: [
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: rowWhiteBg,
                                    borderRadius:
                                    BorderRadius.circular(25),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.person_outline_rounded,
                                        size: 28,
                                        color: textCol,
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Text(
                                          accountUsername,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 16 * fScale,
                                            fontWeight: FontWeight.w400,
                                            color: textCol,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                InkWell(
                                  borderRadius: BorderRadius.circular(25),
                                  onTap: _onChangePasswordPressed,
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: pillBg,
                                      borderRadius:
                                      BorderRadius.circular(25),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.lock_rounded,
                                          size: 28,
                                          color: Color(0xFFE5A93C),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Text(
                                            'Cambiar contraseña',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 16 * fScale,
                                              fontWeight: FontWeight.w400,
                                              color: textCol,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                        ],

                        // 2. BOTÓN PRESIONABLE "Ir a personalización" -> button_size.dart
                        if (showPersonalizationButton) ...[
                          ElevatedButton(
                            onPressed: widget.onPersonalizationTap ??
                                    () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => _isOwnProfile
                                          ? const ButtonSizePage()
                                          : ButtonSizePage(
                                        targetStudentId:
                                        targetUserId,
                                        targetStudentName:
                                        firstName,
                                      ),
                                    ),
                                  );
                                },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: pillBg,
                              foregroundColor: textCol,
                              elevation: 3,
                              shadowColor: Colors.black38,
                              padding: EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 14 * btnScale,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(28),
                                side: BorderSide(
                                  color: primary.withValues(alpha: 0.55),
                                  width: 1.5,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.draw_outlined,
                                  size: 28,
                                  color: textCol,
                                ),
                                Expanded(
                                  child: Text(
                                    'Ir a personalización',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 18 * fScale,
                                      fontWeight: FontWeight.w500,
                                      color: textCol,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 20,
                                  color: textCol,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),
                        ],

                        // Restricciones dietéticas en perfil propio (si tiene alguna)
                        if (_isOwnProfile &&
                            dietaryRestrictions != 'Ninguna') ...[
                          _buildNestedSectionCard(
                            title: 'Restricciones dietéticas',
                            headerColor: pillBg,
                            bodyColor: cardBg,
                            textColor: textCol,
                            fontScale: fScale,
                            leadingIcon: Icons.eco_rounded,
                            leadingIconColor: const Color(0xFFE05A47),
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: rowWhiteBg,
                                borderRadius: BorderRadius.circular(25),
                              ),
                              child: Text(
                                dietaryRestrictions,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15 * fScale,
                                  fontWeight: FontWeight.w400,
                                  color: textCol,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                        ],

                        // 3, 4 y 5: Solo cuando se ve el perfil de otra persona
                        if (!_isOwnProfile) ...[
                          _buildNestedSectionCard(
                            title: 'Restricciones dietéticas',
                            headerColor: pillBg,
                            bodyColor: cardBg,
                            textColor: textCol,
                            fontScale: fScale,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: bgColor,
                                borderRadius: BorderRadius.circular(25),
                              ),
                              child: Text(
                                dietaryRestrictions,
                                style: TextStyle(
                                  fontSize: 15 * fScale,
                                  fontWeight: FontWeight.w400,
                                  color: textCol,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          InkWell(
                            borderRadius: BorderRadius.circular(28),
                            onTap: widget.onScheduleAndTasksTap ??
                                    () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => AddTaskPage(
                                        userRole: "professional",
                                        targetStudentId: targetUserId,
                                        targetStudentName: fullName,
                                        isVirtualTask:
                                        targetUserId != null,
                                      ),
                                    ),
                                  );
                                },
                            child: Container(
                              height: 56 * btnScale,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20),
                              decoration: BoxDecoration(
                                color: pillBg,
                                borderRadius: BorderRadius.circular(28),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Añadir tarea',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 18 * fScale,
                                  fontWeight: FontWeight.w400,
                                  color: textCol,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          InkWell(
                            borderRadius: BorderRadius.circular(28),
                            onTap: widget.onViewScheduleTap ??
                                    () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          ScheduleViewDailyPage(
                                            studentId: targetUserId,
                                            studentName: fullName,
                                          ),
                                    ),
                                  );
                                },
                            child: Container(
                              height: 56 * btnScale,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20),
                              decoration: BoxDecoration(
                                color: pillBg,
                                borderRadius: BorderRadius.circular(28),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Ver horario',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 18 * fScale,
                                  fontWeight: FontWeight.w400,
                                  color: textCol,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          InkWell(
                            borderRadius: BorderRadius.circular(28),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => TaskPoolPage(
                                    userRole: roleKey,
                                    studentId: targetUserId,
                                    studentName: fullName,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              height: 56 * btnScale,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20),
                              decoration: BoxDecoration(
                                color: pillBg,
                                borderRadius: BorderRadius.circular(28),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                'Tareas creadas',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 18 * fScale,
                                  fontWeight: FontWeight.w400,
                                  color: textCol,
                                ),
                              ),
                            ),
                          ),
                        ],

                        // 6. BOTÓN "Ver estadísticas" + BOTÓN INFERIOR "Cerrar Sesión" (en perfil propio)
                        if (_isOwnProfile) ...[
                          const SizedBox(height: 16),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8.0),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(28),
                              onTap: () => _onViewStatisticsTap(
                                  targetUserId, fullName),
                              child: Container(
                                constraints: BoxConstraints(
                                  minHeight: 54 * btnScale,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: statsPillBg,
                                  borderRadius: BorderRadius.circular(28),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'Ver estadísticas',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 18 * fScale,
                                    fontWeight: FontWeight.w400,
                                    color: statsTextColor,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 8.0),
                            child: LogoutButton(),
                          ),
                          const SizedBox(height: 14),
                        ],
                      ],
                    ),
                  ),
                ),

                // 7. BOTÓN VOLVER FIJO ABAJO A LA IZQUIERDA DEL TODO
                const Padding(
                  padding: EdgeInsets.fromLTRB(22.0, 4.0, 22.0, 10.0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: StandardBackButton(),
                  ),
                ),
              ],
            ),
          ),

          // 8. PIE DE PÁGINA COPYRIGHT
          bottomNavigationBar: Container(
            color: cardBg,
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                Icon(Icons.copyright, size: 14, color: textCol),
                const SizedBox(width: 8),
                Text(
                  'Copyright Seluvis, 2026',
                  style: TextStyle(color: textCol, fontSize: 11),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildNestedSectionCard({
    required String title,
    required Color headerColor,
    required Color bodyColor,
    required Color textColor,
    required double fontScale,
    required Widget child,
    IconData? leadingIcon,
    Color? leadingIconColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: headerColor,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leadingIcon != null) ...[
                  Icon(
                    leadingIcon,
                    size: 20 * fontScale,
                    color: leadingIconColor ?? textColor,
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16 * fontScale,
                      fontWeight: FontWeight.w400,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: bodyColor,
              borderRadius: BorderRadius.circular(26),
            ),
            child: child,
          ),
        ],
      ),
    );
  }
}