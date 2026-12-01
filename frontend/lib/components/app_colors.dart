import 'package:flutter/material.dart';
import '../components/user_accesibility_info.dart';

class AppColors {
  static const Color _defaultPrimaryLilac = Color.fromRGBO(168, 101, 140, 1.0); // lila (y7.27.43)
  static const Color _defaultBackground = Color.fromRGBO(232, 227, 224, 1.0);
  static const Color _defaultSoftLilacPill = Color.fromRGBO(201, 184, 194, 1.0);
  static const Color _defaultTaskCardBg = Color.fromRGBO(229, 224, 221, 1.0);
  static const Color completedGreen = Color.fromRGBO(39, 189, 36, 1.0);

  static Color get primaryLilac {
    try {
      return UserAccessibilityInfo().primaryColor;
    } catch (_) {
      return _defaultPrimaryLilac;
    }
  }

  static Color get background {
    try {
      return UserAccessibilityInfo().backgroundColor;
    } catch (_) {
      return _defaultBackground;
    }
  }

  static Color get softLilacPill {
    try {
      return UserAccessibilityInfo().softPillColor;
    } catch (_) {
      return _defaultSoftLilacPill;
    }
  }

  static Color get taskCardBg {
    try {
      return UserAccessibilityInfo().cardColor;
    } catch (_) {
      return _defaultTaskCardBg;
    }
  }
}