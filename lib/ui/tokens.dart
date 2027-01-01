import 'package:flutter/material.dart';

/// The website's design tokens (packages/ui/src/styles/globals.css in
/// iraj-core), so the app and the web look like one product. Change a
/// colour there and here together.
@immutable
class Iraj extends ThemeExtension<Iraj> {
  const Iraj({
    required this.background,
    required this.card,
    required this.foreground,
    required this.muted,
    required this.mutedForeground,
    required this.border,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.accentForeground,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.destructive,
    required this.destructiveSoft,
    required this.info,
    required this.ink,
    required this.inkForeground,
    required this.brandFrom,
    required this.brandTo,
  });

  final Color background;
  final Color card;
  final Color foreground;
  final Color muted;
  final Color mutedForeground;
  final Color border;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color accentForeground;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color destructive;
  final Color destructiveSoft;
  final Color info;

  /// The website's dark sidebar, for the app's headers.
  final Color ink;
  final Color inkForeground;
  final Color brandFrom;
  final Color brandTo;

  LinearGradient get brand => LinearGradient(
        colors: [brandFrom, brandTo],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static const light = Iraj(
    background: Color(0xFFF5F6FA),
    card: Color(0xFFFFFFFF),
    foreground: Color(0xFF101828),
    muted: Color(0xFFF2F4F7),
    mutedForeground: Color(0xFF667085),
    border: Color(0xFFE4E7EC),
    primary: Color(0xFFFF9133),
    onPrimary: Color(0xFF0A0A0A),
    accent: Color(0xFFFFF1E5),
    accentForeground: Color(0xFFB4530A),
    success: Color(0xFF12B76A),
    successSoft: Color(0xFFECFDF3),
    warning: Color(0xFFF79009),
    warningSoft: Color(0xFFFFFAEB),
    destructive: Color(0xFFF04438),
    destructiveSoft: Color(0xFFFEF3F2),
    info: Color(0xFF0BA5EC),
    ink: Color(0xFF0A0A0A),
    inkForeground: Color(0xFFA3A3A3),
    brandFrom: Color(0xFFFF9133),
    brandTo: Color(0xFFFF6A1A),
  );

  static const dark = Iraj(
    background: Color(0xFF0C111D),
    card: Color(0xFF101828),
    foreground: Color(0xFFF2F4F7),
    muted: Color(0xFF1D2939),
    mutedForeground: Color(0xFF98A2B3),
    border: Color(0x1AFFFFFF),
    primary: Color(0xFFFF9F4D),
    onPrimary: Color(0xFF0A0A0A),
    accent: Color(0xFF2A1A0C),
    accentForeground: Color(0xFFFFB27A),
    success: Color(0xFF32D583),
    successSoft: Color(0xFF0B2A1C),
    warning: Color(0xFFFDB022),
    warningSoft: Color(0xFF2A210B),
    destructive: Color(0xFFF97066),
    destructiveSoft: Color(0xFF2D1412),
    info: Color(0xFF36BFFA),
    ink: Color(0xFF050505),
    inkForeground: Color(0xFFA3A3A3),
    brandFrom: Color(0xFFFF9F4D),
    brandTo: Color(0xFFFF6A1A),
  );

  @override
  Iraj copyWith() => this;

  @override
  Iraj lerp(Iraj? other, double t) => t < 0.5 ? this : (other ?? this);
}

extension IrajOf on BuildContext {
  Iraj get iraj => Theme.of(this).extension<Iraj>() ?? Iraj.light;
}

/// The website's radius (0.625rem) and its larger steps.
class Radii {
  static const sm = 8.0;
  static const md = 10.0;
  static const lg = 14.0;
  static const xl = 20.0;
}

/// The website's shadows (shadow-theme-xs / sm / md).
class Shadows {
  static const xs = [
    BoxShadow(color: Color(0x0D101828), blurRadius: 2, offset: Offset(0, 1)),
  ];
  static const sm = [
    BoxShadow(color: Color(0x1A101828), blurRadius: 3, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x0F101828), blurRadius: 2, offset: Offset(0, 1)),
  ];
  static const md = [
    BoxShadow(
        color: Color(0x1A101828),
        blurRadius: 8,
        spreadRadius: -2,
        offset: Offset(0, 4)),
    BoxShadow(
        color: Color(0x0F101828),
        blurRadius: 4,
        spreadRadius: -2,
        offset: Offset(0, 2)),
  ];
}
