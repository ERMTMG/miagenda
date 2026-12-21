import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/components/user_accesibility_info.dart';

void main() {
  group('UserAccessibilityInfo conversores y estado', () {
    test('apiSizeToScale y scaleToApiSize son coherentes', () {
      expect(UserAccessibilityInfo.apiSizeToScale('xs'), 0.80);
      expect(UserAccessibilityInfo.apiSizeToScale('m'), 1.00);
      expect(UserAccessibilityInfo.apiSizeToScale('xl'), 1.38);
      expect(UserAccessibilityInfo.apiSizeToScale(null), 1.00);

      expect(UserAccessibilityInfo.scaleToApiSize(0.80), 'xs');
      expect(UserAccessibilityInfo.scaleToApiSize(1.00), 'm');
      expect(UserAccessibilityInfo.scaleToApiSize(1.40), 'xl');
    });

    test('apiColorToPaletteIndex reconoce colores válidos y hace fallback a 0', () {
      expect(UserAccessibilityInfo.apiColorToPaletteIndex('purple'), 0);
      expect(UserAccessibilityInfo.apiColorToPaletteIndex('BLUE'), 1);
      expect(UserAccessibilityInfo.apiColorToPaletteIndex('green'), 3);
      expect(UserAccessibilityInfo.apiColorToPaletteIndex('desconocido'), 0);
      expect(UserAccessibilityInfo.apiColorToPaletteIndex(null), 0);
    });

    test('applyApiConfig y resetAll restauran valores por defecto', () {
      final info = UserAccessibilityInfo();
      info.resetAll();

      info.applyApiConfig({
        'fontSize': 'l',
        'buttonSize': 'xl',
        'theme': 'dark',
        'themeColor': 'orange',
        'representationMode': 'audio',
        'taskTimeView': 'timer',
        'buttonPosition': 1,
      });

      expect(info.representationMode, 'audio');
      expect(info.taskTimeView, 'timer');
      expect(info.buttonPosition, 1);

      info.resetAll();

      expect(info.representationMode, 'pictogram');
      expect(info.taskTimeView, 'progressbar');
      expect(info.buttonPosition, 0);
      expect(info.lastError, isNull);
    });
  });
}