// SPDX-FileCopyrightText: 2019-Present Christian Kußowski
// SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
// SPDX-FileCopyrightText: 2026 IMFX TECH LTDA
//
// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:fluffychat/config/app_config.dart';
import 'package:fluffychat/config/neurama_palette.dart';
import 'package:fluffychat/config/setting_keys.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

abstract class FluffyThemes {
  static const double columnWidth = 380.0;

  static const double maxTimelineWidth = 1400.0;

  static const double _maxBubbleWidth = 1000.0;

  static const double _bubbleWidthFraction = 0.75;

  /// Largura máxima do balão de mensagem: 75% da área disponível, nunca menos
  /// que o limite histórico (columnWidth * 1.5) e nunca mais que 1000 px.
  static double bubbleMaxWidth(double availableWidth) =>
      (availableWidth * _bubbleWidthFraction).clamp(
        columnWidth * 1.5,
        _maxBubbleWidth,
      );

  static const double navRailWidth = 80.0;

  static bool isColumnModeByWidth(double width) =>
      width > columnWidth * 2 + navRailWidth;

  static bool isColumnMode(BuildContext context) =>
      isColumnModeByWidth(MediaQuery.sizeOf(context).width);

  static bool isThreeColumnMode(BuildContext context) =>
      MediaQuery.sizeOf(context).width > FluffyThemes.columnWidth * 3.5;

  static LinearGradient backgroundGradient(BuildContext context, int alpha) {
    final colorScheme = Theme.of(context).colorScheme;
    return LinearGradient(
      begin: Alignment.topCenter,
      colors: [
        colorScheme.primaryContainer.withAlpha(alpha),
        colorScheme.secondaryContainer.withAlpha(alpha),
        colorScheme.tertiaryContainer.withAlpha(alpha),
        colorScheme.primaryContainer.withAlpha(alpha),
      ],
    );
  }

  static const Duration animationDuration = Duration(milliseconds: 250);
  static const Curve animationCurve = Curves.easeInOut;

  static bool _isDefaultNeuramaSeed(Color? seed) {
    if (seed == null) return true;
    final configured = Color(AppSettings.colorSchemeSeedInt.value);
    return seed.toARGB32() == NeuramaPalette.violet.toARGB32() ||
        seed.toARGB32() == configured.toARGB32() &&
            configured.toARGB32() == NeuramaPalette.violet.toARGB32();
  }

  static ThemeData buildTheme(
    BuildContext context,
    Brightness brightness, [
    Color? seed,
  ]) {
    final useOfficialNeurama = _isDefaultNeuramaSeed(seed);
    final colorScheme = useOfficialNeurama
        ? (brightness == Brightness.dark
              ? NeuramaPalette.darkColorScheme()
              : NeuramaPalette.lightColorScheme())
        : ColorScheme.fromSeed(
            brightness: brightness,
            seedColor: seed ?? Color(AppSettings.colorSchemeSeedInt.value),
            dynamicSchemeVariant: DynamicSchemeVariant.rainbow,
          );
    final isColumnMode = FluffyThemes.isColumnMode(context);
    final dividerColor = colorScheme.outlineVariant;
    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      fontFamily: NeuramaPalette.bodyFont,
    );
    final textTheme = baseTheme.textTheme.copyWith(
      displayLarge: baseTheme.textTheme.displayLarge?.copyWith(
        fontFamily: NeuramaPalette.displayFont,
        fontWeight: FontWeight.w300,
        letterSpacing: -0.6,
      ),
      displayMedium: baseTheme.textTheme.displayMedium?.copyWith(
        fontFamily: NeuramaPalette.displayFont,
        fontWeight: FontWeight.w300,
        letterSpacing: -0.5,
      ),
      displaySmall: baseTheme.textTheme.displaySmall?.copyWith(
        fontFamily: NeuramaPalette.displayFont,
        fontWeight: FontWeight.w300,
        letterSpacing: -0.4,
      ),
      headlineLarge: baseTheme.textTheme.headlineLarge?.copyWith(
        fontFamily: NeuramaPalette.displayFont,
        fontWeight: FontWeight.w300,
        letterSpacing: -0.4,
      ),
      headlineMedium: baseTheme.textTheme.headlineMedium?.copyWith(
        fontFamily: NeuramaPalette.displayFont,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.3,
      ),
      headlineSmall: baseTheme.textTheme.headlineSmall?.copyWith(
        fontFamily: NeuramaPalette.displayFont,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.2,
      ),
      titleLarge: baseTheme.textTheme.titleLarge?.copyWith(
        fontFamily: NeuramaPalette.displayFont,
        fontWeight: FontWeight.w500,
      ),
      titleMedium: baseTheme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      titleSmall: baseTheme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: baseTheme.textTheme.bodyLarge?.copyWith(
        fontWeight: FontWeight.w500,
      ),
      bodyMedium: baseTheme.textTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w500,
      ),
      bodySmall: baseTheme.textTheme.bodySmall?.copyWith(
        fontWeight: FontWeight.w500,
      ),
      labelLarge: baseTheme.textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      labelMedium: baseTheme.textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w500,
      ),
      labelSmall: baseTheme.textTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.w500,
      ),
    );
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: colorScheme.outlineVariant),
    );
    final focusedInputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: colorScheme.primary, width: 1.8),
    );

    return baseTheme.copyWith(
      visualDensity: VisualDensity.standard,
      scaffoldBackgroundColor: colorScheme.surface,
      dividerColor: dividerColor,
      splashColor: colorScheme.primary.withValues(alpha: 0.12),
      highlightColor: colorScheme.primary.withValues(alpha: 0.08),
      hoverColor: colorScheme.primary.withValues(alpha: 0.06),
      focusColor: colorScheme.primary.withValues(alpha: 0.10),
      textTheme: textTheme,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _NeuramaPageTransitionsBuilder(),
          TargetPlatform.fuchsia: _NeuramaPageTransitionsBuilder(),
          TargetPlatform.linux: _NeuramaPageTransitionsBuilder(),
          TargetPlatform.windows: _NeuramaPageTransitionsBuilder(),
        },
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          iconColor: colorScheme.onSurface,
          disabledIconColor: colorScheme.onSurface,
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        selectionColor: colorScheme.primary.withAlpha(64),
        selectionHandleColor: colorScheme.primary,
        cursorColor: colorScheme.primary,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: brightness == Brightness.light
            ? NeuramaPalette.pureWhite
            : colorScheme.surfaceContainerLow,
        border: inputBorder,
        enabledBorder: inputBorder,
        focusedBorder: focusedInputBorder,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
      chipTheme: ChipThemeData(
        showCheckmark: false,
        backgroundColor: colorScheme.surfaceContainer,
        selectedColor: colorScheme.secondaryContainer,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConfig.borderRadius),
        ),
      ),
      appBarTheme: AppBarTheme(
        toolbarHeight: isColumnMode ? 72 : 56,
        surfaceTintColor: Colors.transparent,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        scrolledUnderElevation: 0.5,
        actionsPadding: isColumnMode
            ? const EdgeInsets.symmetric(horizontal: 16.0)
            : null,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: brightness.reversed,
          statusBarBrightness: brightness,
          systemNavigationBarIconBrightness: brightness.reversed,
          systemNavigationBarColor: colorScheme.surface,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorScheme.primary,
          side: BorderSide(width: 1, color: colorScheme.outlineVariant),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          textStyle: const TextStyle(
            fontFamily: NeuramaPalette.bodyFont,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        strokeCap: StrokeCap.round,
        color: colorScheme.primary,
        refreshBackgroundColor: colorScheme.primaryContainer,
      ),
      snackBarTheme: SnackBarThemeData(
        showCloseIcon: isColumnMode,
        behavior: SnackBarBehavior.floating,
        width: isColumnMode ? FluffyThemes.columnWidth * 1.5 : null,
        backgroundColor: brightness == Brightness.light
            ? NeuramaPalette.jacaranda
            : NeuramaPalette.jacarandaElevated,
        contentTextStyle: const TextStyle(
          fontFamily: NeuramaPalette.bodyFont,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: NeuramaPalette.paperWhite,
        ),
        actionTextColor: NeuramaPalette.lime,
        closeIconColor: NeuramaPalette.paperWhite,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
          textStyle: const TextStyle(
            fontFamily: NeuramaPalette.bodyFont,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}

extension on Brightness {
  Brightness get reversed =>
      this == Brightness.dark ? Brightness.light : Brightness.dark;
}

extension BubbleColorTheme on ThemeData {
  Color get bubbleColor => brightness == Brightness.light
      ? colorScheme.primary
      : colorScheme.primaryContainer;

  Color get onBubbleColor => brightness == Brightness.light
      ? colorScheme.onPrimary
      : colorScheme.onPrimaryContainer;

  Color get secondaryBubbleColor => brightness == Brightness.light
      ? Color.lerp(colorScheme.primary, const Color(0xFF8358F7), 0.32)!
      : Color.lerp(colorScheme.primaryContainer, colorScheme.primary, 0.22)!;
}

class _NeuramaPageTransitionsBuilder extends PageTransitionsBuilder {
  const _NeuramaPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final slide = Tween<Offset>(
      begin: const Offset(0.06, 0),
      end: Offset.zero,
    ).animate(curved);
    final scale = Tween<double>(begin: 0.985, end: 1.0).animate(curved);

    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: slide,
        child: ScaleTransition(scale: scale, child: child),
      ),
    );
  }
}
