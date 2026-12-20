import 'package:flutter/material.dart';
import 'arasaac_pictogram_box.dart';
import 'back_buttons.dart';
import 'custom_app_bar.dart';
import 'user_accesibility_info.dart';

class ErrorWindow extends StatelessWidget {
  final String errorMessage;
  final int? pictogramId;
  final String title;
  final String headerText;
  final String footerPromptText;
  final bool showProfileIcon;
  final VoidCallback? onBack;

  const ErrorWindow({
    super.key,
    required this.errorMessage,
    this.pictogramId,
    this.title = 'Ventana de error',
    this.headerText = 'Ha ocurrido un error',
    this.footerPromptText = 'Vuelve a intentarlo!',
    this.showProfileIcon = true,
    this.onBack,
  });

  String? get _pictogramUrl {
    if (pictogramId == null || pictogramId! <= 0) return null;
    return 'https://static.arasaac.org/pictograms/$pictogramId/${pictogramId}_300.png';
  }

  @override
  Widget build(BuildContext context) {
    final accessibility = UserAccessibilityInfo();

    return ListenableBuilder(
      listenable: accessibility,
      builder: (context, _) {
        final Color bgColor = accessibility.backgroundColor;
        final Color textCol = accessibility.textColor;
        final Color outerCardBg = accessibility.isDarkMode
            ? accessibility.cardColor
            : const Color(0xFFE7E4E1);
        final Color innerCardBg = accessibility.isDarkMode
            ? const Color(0xFF3A353C)
            : const Color(0xFFC2BFBD);
        final double fScale = accessibility.fontScale;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: SeluvisAppBar(
            title: title,
            showProfileIcon: showProfileIcon,
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 14),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 28,
                          ),
                          decoration: BoxDecoration(
                            color: outerCardBg,
                            borderRadius: BorderRadius.circular(32),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                headerText,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 28 * fScale,
                                  fontWeight: FontWeight.w400,
                                  color: textCol,
                                ),
                              ),
                              const SizedBox(height: 24),
                              Icon(
                                Icons.badge_outlined,
                                size: 112,
                                color: textCol,
                              ),
                              const SizedBox(height: 26),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 22,
                                ),
                                decoration: BoxDecoration(
                                  color: innerCardBg,
                                  borderRadius: BorderRadius.circular(28),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ArasaacPictogramBox(
                                      imageUrl: _pictogramUrl,
                                      size: 96,
                                      borderRadius: 16,
                                      padding: 4,
                                      backgroundColor: Colors.transparent,
                                    ),
                                    const SizedBox(height: 14),
                                    Text(
                                      errorMessage,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 21 * fScale,
                                        height: 1.25,
                                        fontWeight: FontWeight.w400,
                                        color: textCol,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 28),
                              Text(
                                footerPromptText,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 26 * fScale,
                                  fontWeight: FontWeight.w400,
                                  color: textCol,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FloatingBackButton(
                      onPressed: onBack ?? () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          bottomNavigationBar: Container(
            color: const Color(0xFFD6D3D1),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.copyright, size: 14, color: Colors.black87),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Copyright Seluvis, 2026',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.black87, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}