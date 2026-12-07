// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

/// Paleta oficial Neurama (Canvas #E4E8EA · Paper White · Jacarandá · Violeta · Amarelo-lima).
abstract final class NeuramaPalette {
  static const Color canvasBg = Color(0xFFE4E8EA);
  static const Color canvasDot = Color(0xFFC9D0D3);
  static const Color canvasDotDark = Color(0xFF331438);
  static const Color decorLime = Color(0xFFF3F43C);
  static const Color decorViolet = Color(0xFF7B54F1);
  static const Color paperWhite = Color(0xFFFAFBFF);
  static const Color pureWhite = Color(0xFFFFFFFF);
  static const Color jacaranda = Color(0xFF250026);
  static const Color jacarandaDeep = Color(0xFF160017);
  static const Color jacarandaSurface = Color(0xFF1F0321);
  static const Color jacarandaCard = Color(0xFF2B0A2F);
  static const Color jacarandaElevated = Color(0xFF34113A);
  static const Color violet = Color(0xFF683AF2);
  static const Color violetHover = Color(0xFF582CE0);
  static const Color violetLight = Color(0xFFC4B0FC);
  static const Color violetSoft = Color(0xFFF3EEFF);
  static const Color violetSurface = Color(0xFFF5F3FC);
  static const Color violetBorder = Color(0xFFE5DFF2);
  static const Color violetDarkBorder = Color(0xFF41204A);
  static const Color lime = Color(0xFFF4F529);
  static const Color mutedLight = Color(0xFF6E687B);
  static const Color mutedDark = Color(0xFFB8AFC6);
  static const Color errorLight = Color(0xFFDC2626);
  static const Color errorDark = Color(0xFFF87171);

  static const String displayFont = 'Nohemi';
  static const String bodyFont = 'Red Hat Text';
  static const String monoFont = 'Red Hat Mono';

  static ColorScheme lightColorScheme() => const ColorScheme(
    brightness: Brightness.light,
    primary: violet,
    onPrimary: paperWhite,
    primaryContainer: violetSoft,
    onPrimaryContainer: jacaranda,
    primaryFixed: violetSoft,
    primaryFixedDim: Color(0xFFDDD1FF),
    onPrimaryFixed: jacaranda,
    onPrimaryFixedVariant: violetHover,
    secondary: jacaranda,
    onSecondary: paperWhite,
    secondaryContainer: violetSoft,
    onSecondaryContainer: jacaranda,
    tertiary: Color(0xFF4F28C8),
    onTertiary: paperWhite,
    tertiaryContainer: Color(0xFFECE6FF),
    onTertiaryContainer: jacaranda,
    error: errorLight,
    onError: pureWhite,
    errorContainer: Color(0xFFFEE2E2),
    onErrorContainer: Color(0xFF7F1D1D),
    surface: paperWhite,
    onSurface: jacaranda,
    onSurfaceVariant: mutedLight,
    surfaceDim: Color(0xFFEFEBF9),
    surfaceBright: pureWhite,
    surfaceContainerLowest: pureWhite,
    surfaceContainerLow: paperWhite,
    surfaceContainer: violetSurface,
    surfaceContainerHigh: Color(0xFFEEEAF8),
    surfaceContainerHighest: Color(0xFFE6E0F5),
    outline: Color(0xFF9F96B2),
    outlineVariant: violetBorder,
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: jacaranda,
    onInverseSurface: paperWhite,
    inversePrimary: violetLight,
  );

  static ColorScheme darkColorScheme() => const ColorScheme(
    brightness: Brightness.dark,
    primary: violetLight,
    onPrimary: jacarandaDeep,
    primaryContainer: violet,
    onPrimaryContainer: paperWhite,
    primaryFixed: violetSoft,
    primaryFixedDim: violetLight,
    onPrimaryFixed: jacarandaDeep,
    onPrimaryFixedVariant: violet,
    secondary: Color(0xFFD8CCF2),
    onSecondary: jacarandaDeep,
    secondaryContainer: Color(0xFF341545),
    onSecondaryContainer: paperWhite,
    tertiary: lime,
    onTertiary: jacarandaDeep,
    tertiaryContainer: Color(0xFF3E1C4E),
    onTertiaryContainer: paperWhite,
    error: errorDark,
    onError: jacarandaDeep,
    errorContainer: Color(0xFF4C111B),
    onErrorContainer: Color(0xFFFECACA),
    surface: jacarandaDeep,
    onSurface: paperWhite,
    onSurfaceVariant: mutedDark,
    surfaceDim: Color(0xFF110012),
    surfaceBright: jacarandaElevated,
    surfaceContainerLowest: Color(0xFF100011),
    surfaceContainerLow: jacarandaSurface,
    surfaceContainer: jacaranda,
    surfaceContainerHigh: jacarandaCard,
    surfaceContainerHighest: jacarandaElevated,
    outline: Color(0xFF7B5788),
    outlineVariant: violetDarkBorder,
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
    inverseSurface: paperWhite,
    onInverseSurface: jacaranda,
    inversePrimary: violet,
  );
}
