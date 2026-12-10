import 'package:flutter/material.dart';

/// Hệ màu Warm Romantic Bento theo `DESIGN.md` (Light Warm Cream & Dark Cozy Plum-Charcoal).
@immutable
class LoveSyncColors extends ThemeExtension<LoveSyncColors> {
  const LoveSyncColors({
    required this.background,
    required this.surface,
    required this.surfaceWarm,
    required this.border,
    required this.ink,
    required this.inkMuted,
    required this.primaryRose,
    required this.primaryRoseDeep,
    required this.primaryRoseSoft,
    required this.secondaryPeach,
    required this.secondaryPeachSoft,
    required this.successSage,
    required this.warningAmber,
    required this.dangerCrimson,
    required this.loveGradient,
  });

  final Color background;
  final Color surface;
  final Color surfaceWarm;
  final Color border;
  final Color ink;
  final Color inkMuted;
  final Color primaryRose;
  final Color primaryRoseDeep;
  final Color primaryRoseSoft;
  final Color secondaryPeach;
  final Color secondaryPeachSoft;
  final Color successSage;
  final Color warningAmber;
  final Color dangerCrimson;
  final LinearGradient loveGradient;

  static const light = LoveSyncColors(
    background: Color(0xFFFFFBF7),
    surface: Color(0xFFFFFFFF),
    surfaceWarm: Color(0xFFFFF5F7),
    border: Color(0xFFF3E4E8),
    ink: Color(0xFF1E161A),
    inkMuted: Color(0xFF6B5A62),
    primaryRose: Color(0xFFE83E6B),
    primaryRoseDeep: Color(0xFFC62856),
    primaryRoseSoft: Color(0xFFFFE5EC),
    secondaryPeach: Color(0xFFFF8C6B),
    secondaryPeachSoft: Color(0xFFFFF0E6),
    successSage: Color(0xFF2EAD74),
    warningAmber: Color(0xFFF59E0B),
    dangerCrimson: Color(0xFFDC2626),
    loveGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFE83E6B), Color(0xFFFF8C6B)],
    ),
  );

  static const dark = LoveSyncColors(
    background: Color(0xFF141016),
    surface: Color(0xFF1E1822),
    surfaceWarm: Color(0xFF29212E),
    border: Color(0xFF362B3D),
    ink: Color(0xFFFBF5F8),
    inkMuted: Color(0xFFB4A3AE),
    primaryRose: Color(0xFFFF658E),
    primaryRoseDeep: Color(0xFFFF85A6),
    primaryRoseSoft: Color(0xFF3B1F2D),
    secondaryPeach: Color(0xFFFF9B7D),
    secondaryPeachSoft: Color(0xFF35241E),
    successSage: Color(0xFF3FD190),
    warningAmber: Color(0xFFFBBF24),
    dangerCrimson: Color(0xFFF87171),
    loveGradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFE83E6B), Color(0xFFFF8C6B)],
    ),
  );

  @override
  LoveSyncColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceWarm,
    Color? border,
    Color? ink,
    Color? inkMuted,
    Color? primaryRose,
    Color? primaryRoseDeep,
    Color? primaryRoseSoft,
    Color? secondaryPeach,
    Color? secondaryPeachSoft,
    Color? successSage,
    Color? warningAmber,
    Color? dangerCrimson,
    LinearGradient? loveGradient,
  }) {
    return LoveSyncColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceWarm: surfaceWarm ?? this.surfaceWarm,
      border: border ?? this.border,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      primaryRose: primaryRose ?? this.primaryRose,
      primaryRoseDeep: primaryRoseDeep ?? this.primaryRoseDeep,
      primaryRoseSoft: primaryRoseSoft ?? this.primaryRoseSoft,
      secondaryPeach: secondaryPeach ?? this.secondaryPeach,
      secondaryPeachSoft: secondaryPeachSoft ?? this.secondaryPeachSoft,
      successSage: successSage ?? this.successSage,
      warningAmber: warningAmber ?? this.warningAmber,
      dangerCrimson: dangerCrimson ?? this.dangerCrimson,
      loveGradient: loveGradient ?? this.loveGradient,
    );
  }

  @override
  LoveSyncColors lerp(ThemeExtension<LoveSyncColors>? other, double t) {
    if (other is! LoveSyncColors) return this;
    return LoveSyncColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceWarm: Color.lerp(surfaceWarm, other.surfaceWarm, t)!,
      border: Color.lerp(border, other.border, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      primaryRose: Color.lerp(primaryRose, other.primaryRose, t)!,
      primaryRoseDeep: Color.lerp(primaryRoseDeep, other.primaryRoseDeep, t)!,
      primaryRoseSoft: Color.lerp(primaryRoseSoft, other.primaryRoseSoft, t)!,
      secondaryPeach: Color.lerp(secondaryPeach, other.secondaryPeach, t)!,
      secondaryPeachSoft:
          Color.lerp(secondaryPeachSoft, other.secondaryPeachSoft, t)!,
      successSage: Color.lerp(successSage, other.successSage, t)!,
      warningAmber: Color.lerp(warningAmber, other.warningAmber, t)!,
      dangerCrimson: Color.lerp(dangerCrimson, other.dangerCrimson, t)!,
      loveGradient: LinearGradient.lerp(loveGradient, other.loveGradient, t)!,
    );
  }
}

extension LoveSyncThemeContext on BuildContext {
  LoveSyncColors get loveColors =>
      Theme.of(this).extension<LoveSyncColors>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? LoveSyncColors.dark
          : LoveSyncColors.light);
}
