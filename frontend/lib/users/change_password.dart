import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import '../api/arasaac_service.dart';
import '../api/auth_service.dart';
import '../components/app_colors.dart';
import '../components/user_accesibility_info.dart';

class _PasswordSlotEntry {
  final String keyword;
  final ArasaacPictogram pictogram;

  const _PasswordSlotEntry({
    required this.keyword,
    required this.pictogram,
  });
}

class ChangePasswordPage extends StatefulWidget {
  final bool isStudent;

  const ChangePasswordPage({
    super.key,
    required this.isStudent,
  });

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final ArasaacService _arasaacService = ArasaacService();
  final AuthService _authService = AuthService();
  final UserAccessibilityInfo _accessibility = UserAccessibilityInfo();

  final TextEditingController _oldTextController = TextEditingController();
  final TextEditingController _newTextController = TextEditingController();
  final TextEditingController _confirmTextController = TextEditingController();

  // Pictogramas de cabecera y acción
  ArasaacPictogram? _pictoLlave;
  ArasaacPictogram? _pictoMeter;
  ArasaacPictogram? _pictoContrasena;
  ArasaacPictogram? _pictoContinuar;
  ArasaacPictogram? _pictoAcabar;

  // Mismos 11 pictogramas que en AccessibleLoginPasswordPage
  static const List<String> _keywordsTeclado = [
    'tortuga',
    'pollito',
    'caracol',
    'cactus',
    'hoja',
    'girasol',
    'barco',
    'avión',
    'coche',
    'campana',
    'guitarra',
  ];

  final List<ArasaacPictogram?> _tecladoPictogramas = List.filled(11, null);
  final List<_PasswordSlotEntry?> _oldPasswordSlots = List.filled(4, null);
  final List<_PasswordSlotEntry?> _newPasswordSlots = List.filled(4, null);

  // Paso 1 = contraseña actual | Paso 2 = nueva contraseña
  int _step = 1;
  late bool _useTextMode;
  String _savedOldPassword = '';

  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  bool _isLoading = false;
  bool _isSubmitting = false;

  List<_PasswordSlotEntry?> get _activeSlots =>
      _step == 1 ? _oldPasswordSlots : _newPasswordSlots;

  String _slotsToString(List<_PasswordSlotEntry?> slots) =>
      slots.map((slot) => slot?.keyword ?? '').join();

  @override
  void initState() {
    super.initState();
    _useTextMode = !widget.isStudent;
    _oldTextController.addListener(_onTextControllerChanged);
    _newTextController.addListener(_onTextControllerChanged);
    _confirmTextController.addListener(_onTextControllerChanged);

    if (widget.isStudent) {
      _loadAllPictograms();
    }
  }

  void _onTextControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _oldTextController.removeListener(_onTextControllerChanged);
    _newTextController.removeListener(_onTextControllerChanged);
    _confirmTextController.removeListener(_onTextControllerChanged);
    _oldTextController.dispose();
    _newTextController.dispose();
    _confirmTextController.dispose();
    super.dispose();
  }

  Future<void> _loadAllPictograms() async {
    setState(() => _isLoading = true);
    try {
      final headerFutures = [
        _arasaacService.searchPictograms('llave'),
        _arasaacService.searchPictograms('meter'),
        _arasaacService.searchPictograms('contraseña'),
        _arasaacService.searchPictograms('siguiente'),
        _arasaacService.searchPictograms('acabar'),
      ];

      final keyboardFutures = _keywordsTeclado
          .map((word) => _arasaacService.searchPictograms(word))
          .toList();

      final results = await Future.wait([...headerFutures, ...keyboardFutures]);

      if (!mounted) return;
      setState(() {
        if (results[0].isNotEmpty) _pictoLlave = results[0].first;
        if (results[1].isNotEmpty) _pictoMeter = results[1].first;
        if (results[2].isNotEmpty) _pictoContrasena = results[2].first;
        if (results[3].isNotEmpty) _pictoContinuar = results[3].first;
        if (results[4].isNotEmpty) _pictoAcabar = results[4].first;

        for (int i = 0; i < _keywordsTeclado.length; i++) {
          final list = results[5 + i];
          if (list.isNotEmpty) {
            _tecladoPictogramas[i] = list.first;
          }
        }
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _onPictogramPressed(int index) {
    final picto = _tecladoPictogramas[index];
    if (picto == null) return;

    final slots = _activeSlots;
    final int nextEmptyIndex = slots.indexWhere((slot) => slot == null);
    if (nextEmptyIndex != -1) {
      final String word = _keywordsTeclado[index];
      setState(() {
        slots[nextEmptyIndex] = _PasswordSlotEntry(
          keyword: word,
          pictogram: picto,
        );
      });
      final int filledCount = slots.where((slot) => slot != null).length;
      SemanticsService.sendAnnouncement(
        View.of(context),
        'Añadido $word, $filledCount de 4',
        TextDirection.ltr,
      );
    }
  }

  void _deleteLastPictogramSlot() {
    final slots = _activeSlots;
    final int lastFilledIndex = slots.lastIndexWhere((slot) => slot != null);
    if (lastFilledIndex == -1) return;

    final String removedWord = slots[lastFilledIndex]!.keyword;
    setState(() {
      slots[lastFilledIndex] = null;
    });
    final int remainingCount = slots.where((slot) => slot != null).length;
    SemanticsService.sendAnnouncement(
      View.of(context),
      'Borrado $removedWord, quedan $remainingCount de 4',
      TextDirection.ltr,
    );
  }

  void _clearTextController(
      TextEditingController controller,
      String fieldLabel,
      ) {
    if (controller.text.isEmpty) return;
    controller.clear();
    SemanticsService.sendAnnouncement(
      View.of(context),
      '$fieldLabel borrada',
      TextDirection.ltr,
    );
  }

  void _clearLastOrBack() {
    if (!_useTextMode) {
      final slots = _activeSlots;
      final int lastFilledIndex = slots.lastIndexWhere((slot) => slot != null);
      if (lastFilledIndex != -1) {
        setState(() {
          slots[lastFilledIndex] = null;
        });
        return;
      }
    }

    if (_step == 2) {
      FocusScope.of(context).unfocus();
      setState(() {
        _step = 1;
        if (widget.isStudent) {
          _useTextMode = false;
        }
      });
    } else {
      Navigator.pop(context);
    }
  }

  void _showSnack(String message, {Color backgroundColor = Colors.orange}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _onContinueStep1() {
    final String oldPassword;

    if (_useTextMode) {
      oldPassword = _oldTextController.text.trim();
      if (oldPassword.length < 8) {
        _showSnack('La contraseña actual debe tener al menos 8 caracteres');
        return;
      }
    } else {
      if (_oldPasswordSlots.any((slot) => slot == null)) {
        _showSnack('Selecciona los 4 pictogramas de tu contraseña actual');
        return;
      }
      oldPassword = _slotsToString(_oldPasswordSlots);
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _savedOldPassword = oldPassword;
      _step = 2;
      // En alumnos, al pasar a la nueva contraseña vuelve a salir la vista de pictogramas
      if (widget.isStudent) {
        _useTextMode = false;
      }
    });
  }

  Future<void> _submitNewPassword() async {
    if (_isSubmitting) return;

    final String newPassword;

    if (_useTextMode) {
      newPassword = _newTextController.text.trim();
      final String confirmPassword = _confirmTextController.text.trim();
      if (newPassword.length < 8) {
        _showSnack('La nueva contraseña debe tener al menos 8 caracteres');
        return;
      }
      if (newPassword != confirmPassword) {
        _showSnack('Las contraseñas nuevas no coinciden');
        return;
      }
    } else {
      if (_newPasswordSlots.any((slot) => slot == null)) {
        _showSnack('Selecciona los 4 pictogramas de tu nueva contraseña');
        return;
      }
      newPassword = _slotsToString(_newPasswordSlots);
    }

    if (newPassword == _savedOldPassword) {
      _showSnack('La nueva contraseña debe ser diferente a la actual');
      return;
    }

    setState(() => _isSubmitting = true);
    final bool ok =
    await _authService.changePassword(_savedOldPassword, newPassword);

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (ok) {
      FocusScope.of(context).unfocus();
      _showSnack(
        'Contraseña actualizada correctamente',
        backgroundColor: Colors.green,
      );
      Navigator.pop(context, true);
      return;
    }

    // Si la contraseña actual era incorrecta, volvemos al paso 1 limpiando las casillas
    setState(() {
      _step = 1;
      _savedOldPassword = '';
      for (int i = 0; i < 4; i++) {
        _oldPasswordSlots[i] = null;
        _newPasswordSlots[i] = null;
      }
      _oldTextController.clear();
      _newTextController.clear();
      _confirmTextController.clear();
      if (widget.isStudent) {
        _useTextMode = false;
      }
    });

    _showSnack(
      _authService.lastError ??
          'Contraseña actual incorrecta. Inténtalo de nuevo.',
      backgroundColor: Colors.red,
    );
  }

  Widget _buildSideDeleteButton({
    required bool enabled,
    required String semanticLabel,
    required VoidCallback onPressed,
    required double btnScale,
  }) {
    final double size = (48 * btnScale).clamp(48.0, 60.0);

    return Semantics(
      button: true,
      enabled: enabled,
      label: semanticLabel,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.42,
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Colors.black54, width: 1.5),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: enabled ? onPressed : null,
            child: SizedBox(
              width: size,
              height: size,
              child: Center(
                child: Icon(
                  Icons.backspace_outlined,
                  size: 24 * btnScale,
                  color: Colors.black87,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeSwitchButton(double btnScale, double fScale) {
    return Semantics(
      button: true,
      label: _useTextMode
          ? 'Cambiar a modo pictogramas'
          : 'Cambiar a modo texto',
      child: OutlinedButton.icon(
        onPressed: () {
          FocusScope.of(context).unfocus();
          setState(() {
            _useTextMode = !_useTextMode;
          });
        },
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black87,
          side: const BorderSide(color: Colors.black54, width: 1.5),
          minimumSize: Size(48 * btnScale, 46 * btnScale),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
        ),
        icon: Icon(
          _useTextMode ? Icons.grid_view_rounded : Icons.keyboard_alt_outlined,
          size: 20 * btnScale,
          color: Colors.black87,
        ),
        label: Text(
          _useTextMode ? 'Cambiar a modo pictogramas' : 'Cambiar a modo texto',
          style: TextStyle(
            fontSize: 13.5 * fScale,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _buildPictogramInterface(double btnScale, double fScale) {
    final slots = _activeSlots;
    final bool isStep1 = _step == 1;
    final ArasaacPictogram? actionPicto =
    isStep1 ? _pictoContinuar : _pictoAcabar;
    final String actionLabel = isStep1 ? 'Continuar' : 'Acabar';
    final IconData actionFallbackIcon =
    isStep1 ? Icons.arrow_forward_rounded : Icons.check_circle_outline;
    final bool hasAnySlot = slots.any((slot) => slot != null);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 4 CUADRADOS GRISES DE ENTRADA + BOTÓN BORRAR AL LADO
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(4, (index) {
                    final slot = slots[index];
                    final String slotLabel = slot != null
                        ? 'Casilla ${index + 1}: ${slot.keyword}. Toca para borrar'
                        : 'Casilla ${index + 1} vacía';

                    return Semantics(
                      button: slot != null,
                      label: slotLabel,
                      child: GestureDetector(
                        onTap: slot != null
                            ? () {
                          final String removedWord = slot.keyword;
                          setState(() {
                            slots[index] = null;
                          });
                          SemanticsService.sendAnnouncement(
                            View.of(context),
                            'Borrado $removedWord de la casilla ${index + 1}',
                            TextDirection.ltr,
                          );
                        }
                            : null,
                        child: Container(
                          width: 62,
                          height: 58,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.grey[400],
                            borderRadius: BorderRadius.circular(14),
                            border: slot != null
                                ? Border.all(
                              color: AppColors.primaryLilac,
                              width: 2.0,
                            )
                                : null,
                          ),
                          child: slot != null
                              ? Image.network(
                            slot.pictogram.imageUrl,
                            fit: BoxFit.contain,
                          )
                              : const SizedBox.shrink(),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(width: 10),
              _buildSideDeleteButton(
                enabled: hasAnySlot && !_isSubmitting,
                semanticLabel: 'Borrar último pictograma introducido',
                onPressed: _deleteLastPictogramSlot,
                btnScale: btnScale,
              ),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // CUADRÍCULA DE 3x4: 11 PICTOGRAMAS DE ARASAAC + BOTÓN "CONTINUAR" / "ACABAR"
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 12,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 18,
              mainAxisSpacing: 14,
              childAspectRatio: 1.0,
            ),
            itemBuilder: (context, index) {
              // Casilla 12 (índice 11): Botón blanco redondeado "Continuar" o "Acabar"
              if (index == 11) {
                return Semantics(
                  button: true,
                  enabled: !_isSubmitting,
                  label: actionLabel,
                  child: GestureDetector(
                    onTap: _isSubmitting
                        ? null
                        : (isStep1 ? _onContinueStep1 : _submitNewPassword),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.black12),
                      ),
                      child: _isSubmitting
                          ? Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryLilac,
                        ),
                      )
                          : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: actionPicto != null
                                ? Image.network(
                              actionPicto.imageUrl,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => Icon(
                                actionFallbackIcon,
                                size: 36,
                                color: Colors.black,
                              ),
                            )
                                : Icon(
                              actionFallbackIcon,
                              size: 36,
                              color: Colors.black,
                            ),
                          ),
                          Text(
                            actionLabel,
                            style: TextStyle(
                              fontSize: 13 * fScale,
                              fontWeight: FontWeight.w600,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              // Casillas 0..10: Los 11 pictogramas de ARASAAC
              final picto = _tecladoPictogramas[index];
              final String word = _keywordsTeclado[index];
              return Semantics(
                button: true,
                label: 'Pictograma $word',
                child: GestureDetector(
                  onTap: () => _onPictogramPressed(index),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: picto != null
                        ? Image.network(
                      picto.imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.image_outlined,
                        size: 40,
                        color: Colors.black54,
                      ),
                    )
                        : const Center(
                      child: Icon(
                        Icons.image_outlined,
                        size: 36,
                        color: Colors.black38,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildInputWithSideDelete({
    required TextEditingController controller,
    required String labelText,
    required bool obscureText,
    required VoidCallback onToggleObscure,
    required String obscureTooltip,
    required String deleteSemanticLabel,
    required double btnScale,
    required double fScale,
    String? hintText,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            obscureText: obscureText,
            style: TextStyle(fontSize: 16 * fScale, color: Colors.black87),
            decoration: InputDecoration(
              labelText: labelText,
              hintText: hintText,
              filled: true,
              fillColor: Colors.white,
              contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: Colors.black26),
              ),
              suffixIcon: IconButton(
                tooltip: obscureTooltip,
                icon: Icon(
                  obscureText
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: Colors.black87,
                ),
                onPressed: onToggleObscure,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        _buildSideDeleteButton(
          enabled: controller.text.isNotEmpty && !_isSubmitting,
          semanticLabel: deleteSemanticLabel,
          onPressed: () => _clearTextController(controller, labelText),
          btnScale: btnScale,
        ),
      ],
    );
  }

  Widget _buildTextInterface(double btnScale, double fScale) {
    final bool isStep1 = _step == 1;

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isStep1) ...[
            _buildInputWithSideDelete(
              controller: _oldTextController,
              labelText: 'Contraseña actual',
              hintText: 'Mínimo 8 caracteres',
              obscureText: _obscureOld,
              onToggleObscure: () => setState(() => _obscureOld = !_obscureOld),
              obscureTooltip: _obscureOld
                  ? 'Mostrar contraseña actual'
                  : 'Ocultar contraseña actual',
              deleteSemanticLabel: 'Borrar contraseña actual',
              btnScale: btnScale,
              fScale: fScale,
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 52 * btnScale,
              child: ElevatedButton.icon(
                onPressed: _onContinueStep1,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLilac,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(
                  'Continuar',
                  style: TextStyle(
                    fontSize: 17 * fScale,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ] else ...[
            _buildInputWithSideDelete(
              controller: _newTextController,
              labelText: 'Nueva contraseña',
              hintText: 'Mínimo 8 caracteres',
              obscureText: _obscureNew,
              onToggleObscure: () => setState(() => _obscureNew = !_obscureNew),
              obscureTooltip: _obscureNew
                  ? 'Mostrar nueva contraseña'
                  : 'Ocultar nueva contraseña',
              deleteSemanticLabel: 'Borrar nueva contraseña',
              btnScale: btnScale,
              fScale: fScale,
            ),
            const SizedBox(height: 14),
            _buildInputWithSideDelete(
              controller: _confirmTextController,
              labelText: 'Repetir nueva contraseña',
              obscureText: _obscureConfirm,
              onToggleObscure: () =>
                  setState(() => _obscureConfirm = !_obscureConfirm),
              obscureTooltip: _obscureConfirm
                  ? 'Mostrar confirmación de contraseña'
                  : 'Ocultar confirmación de contraseña',
              deleteSemanticLabel: 'Borrar repetir nueva contraseña',
              btnScale: btnScale,
              fScale: fScale,
            ),
            const SizedBox(height: 22),
            SizedBox(
              height: 52 * btnScale,
              child: ElevatedButton.icon(
                onPressed: _isSubmitting ? null : _submitNewPassword,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryLilac,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                  elevation: 0,
                ),
                icon: _isSubmitting
                    ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.black,
                  ),
                )
                    : const Icon(Icons.check_circle_outline),
                label: Text(
                  'Acabar',
                  style: TextStyle(
                    fontSize: 17 * fScale,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isStep1 = _step == 1;
    final String stepTitle = isStep1 ? 'Contraseña actual' : 'Nueva contraseña';

    return ListenableBuilder(
      listenable: _accessibility,
      builder: (context, _) {
        final double btnScale = _accessibility.buttonScale.clamp(0.85, 1.25);
        final double fScale = _accessibility.fontScale;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.primaryLilac,
            foregroundColor: Colors.black,
            automaticallyImplyLeading: false,
            elevation: 0,
            leadingWidth: 90,
            leading: Padding(
              padding: const EdgeInsets.only(left: 12.0, top: 6.0, bottom: 6.0),
              child: Image.asset(
                'imgs/seluvis.png',
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                const Icon(Icons.school, color: Colors.white),
              ),
            ),
            title: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_pictoLlave != null)
                  Image.network(
                    _pictoLlave!.imageUrl,
                    width: 28,
                    height: 28,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                    const Icon(Icons.vpn_key, size: 24, color: Colors.amber),
                  )
                else
                  const Icon(Icons.vpn_key, size: 24, color: Colors.amber),
                const SizedBox(width: 8),
                const Flexible(
                  child: Text(
                    'Cambiar contraseña',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 20,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            centerTitle: true,
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding:
              const EdgeInsets.symmetric(horizontal: 24.0, vertical: 14.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // FILA SUPERIOR: Botón circular volver/borrar + Pictogramas del paso actual
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Semantics(
                        button: true,
                        label: (!_useTextMode &&
                            _activeSlots.any((s) => s != null))
                            ? 'Borrar último pictograma'
                            : (_step == 2 ? 'Volver al paso 1' : 'Volver'),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _clearLastOrBack,
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border:
                              Border.all(color: Colors.black, width: 3.0),
                            ),
                            child: Center(
                              child: Icon(
                                (!_useTextMode &&
                                    _activeSlots.any((s) => s != null))
                                    ? Icons.refresh_rounded
                                    : Icons.arrow_back_rounded,
                                size: 32,
                                color: Colors.black,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Expanded(child: SizedBox()),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.isStudent) ...[
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_pictoMeter != null)
                                  Image.network(
                                    _pictoMeter!.imageUrl,
                                    width: 44,
                                    height: 44,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.move_to_inbox,
                                      size: 38,
                                      color: Colors.black87,
                                    ),
                                  )
                                else
                                  const Icon(
                                    Icons.move_to_inbox,
                                    size: 38,
                                    color: Colors.black87,
                                  ),
                                const SizedBox(width: 8),
                                if (_pictoContrasena != null)
                                  Image.network(
                                    _pictoContrasena!.imageUrl,
                                    width: 44,
                                    height: 44,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => const Icon(
                                      Icons.lock_outline,
                                      size: 38,
                                      color: Colors.amber,
                                    ),
                                  )
                                else
                                  const Icon(
                                    Icons.lock_outline,
                                    size: 38,
                                    color: Colors.amber,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                          ],
                          Text(
                            stepTitle,
                            style: TextStyle(
                              fontSize: 16 * fScale,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            'Paso $_step de 2',
                            style: TextStyle(
                              fontSize: 12 * fScale,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                      const Expanded(child: SizedBox()),
                      const SizedBox(width: 52),
                    ],
                  ),

                  // BOTÓN PARA ALTERNAR MODO TEXTO / PICTOGRAMAS (solo alumnos)
                  if (widget.isStudent) ...[
                    const SizedBox(height: 12),
                    _buildModeSwitchButton(btnScale, fScale),
                  ],

                  const SizedBox(height: 18),

                  // CONTENIDO CENTRAL
                  if (_isLoading)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 80.0),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primaryLilac,
                        ),
                      ),
                    )
                  else if (_useTextMode)
                    _buildTextInterface(btnScale, fScale)
                  else
                    _buildPictogramInterface(btnScale, fScale),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}