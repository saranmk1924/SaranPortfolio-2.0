import 'package:material_ui/material_ui.dart';

abstract final class GlacierTheme {
  static const dark = ColorScheme.dark(
    primary: Color(0xFF8DDDF5),
    onPrimary: Color(0xFF092235),
    surface: Color(0xFF0A1726),
    onSurface: Color(0xFFF4FAFF),
    onSurfaceVariant: Color(0xFFB8CDDC),
    surfaceContainer: Color(0xFF102439),
    surfaceContainerHigh: Color(0xFF142B3D),
    outline: Color(0xFF627F96),
    outlineVariant: Color(0xFF2E4A61),
  );

  static const light = ColorScheme.light(
    primary: Color(0xFF155476),
    onPrimary: Color(0xFFF4FAFF),
    surface: Color(0xFFF4FAFF),
    onSurface: Color(0xFF10263B),
    onSurfaceVariant: Color(0xFF405D73),
    surfaceContainer: Color(0xFFE9F4FB),
    surfaceContainerHigh: Color(0xFFD9F0FF),
    outline: Color(0xFF58768D),
    outlineVariant: Color(0xFFBACFDE),
  );

  static ThemeData build(ColorScheme colors) {
    final base = ThemeData(useMaterial3: true, colorScheme: colors);
    final hover = WidgetStateProperty.resolveWith<Color?>(
      (states) =>
          states.contains(WidgetState.hovered) &&
              !states.contains(WidgetState.disabled) &&
              !states.contains(WidgetState.focused) &&
              !states.contains(WidgetState.pressed)
          ? colors.primary.withValues(alpha: 0.10)
          : null,
    );
    final hoverStyle = ButtonStyle(overlayColor: hover);
    return base.copyWith(
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => colors.primary.withValues(
            alpha:
                states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.dragged)
                ? 0.95
                : 0.70,
          ),
        ),
        trackColor: WidgetStatePropertyAll(
          colors.primary.withValues(alpha: 0.07),
        ),
        trackBorderColor: const WidgetStatePropertyAll(Colors.transparent),
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(8),
        crossAxisMargin: 0,
      ),
      textButtonTheme: TextButtonThemeData(style: hoverStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(style: hoverStyle),
      iconButtonTheme: IconButtonThemeData(style: hoverStyle),
      scaffoldBackgroundColor: colors.surface,
      textTheme: base.textTheme
          .copyWith(
            displayLarge: const TextStyle(
              fontSize: 84,
              height: 1,
              fontWeight: FontWeight.w700,
              letterSpacing: -4,
            ),
            displayMedium: const TextStyle(
              fontSize: 66,
              height: 1.02,
              fontWeight: FontWeight.w700,
              letterSpacing: -3,
            ),
            displaySmall: const TextStyle(
              fontSize: 48,
              height: 1.04,
              fontWeight: FontWeight.w700,
              letterSpacing: -2,
            ),
            titleLarge: const TextStyle(
              fontSize: 22,
              height: 1.3,
              fontWeight: FontWeight.w500,
            ),
            bodyLarge: const TextStyle(fontSize: 17, height: 1.6),
          )
          .apply(bodyColor: colors.onSurface, displayColor: colors.onSurface),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 48)).copyWith(
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (hover.resolve(states) == null) return null;
            return colors.onPrimary.withValues(alpha: 0.10);
          }),
        ),
      ),
    );
  }
}
