import 'package:flutter/material.dart';

/// The app-wide Material theme: TripTriva green on white.
///
/// Screens draw most of their own chrome, but every stock widget — dialogs,
/// date and time pickers, bottom sheets, menus, checkboxes, switches,
/// progress spinners, text buttons, text selection — takes its colours from
/// here. Without it they fall back to Material 3's default purple.
abstract final class AppTheme {
  /// TripTriva green — the brand colour used across the screens.
  static const green = Color(0xFF1F7A63);

  /// The darker green of the brand gradient.
  static const greenDark = Color(0xFF004D3C);

  /// A pale wash of the green, for selected chips and segments.
  static const greenTint = Color(0xFFE4F2EE);

  /// The brand blue (second colour of the gradient).
  static const blue = Color(0xFF2D9CDB);

  static const white = Colors.white;
  static const ink = Color(0xFF1A1C1E);
  static const body = Color(0xFF4A4F4C);
  static const hairline = Color(0xFFD9D9D9);
  static const danger = Color(0xFFD64545);

  static const _radius = 20.0;

  static final ThemeData light = _build();

  static ThemeData _build() {
    final scheme = ColorScheme.fromSeed(
      seedColor: green,
      brightness: Brightness.light,
    ).copyWith(
      primary: green,
      onPrimary: white,
      primaryContainer: greenTint,
      onPrimaryContainer: greenDark,
      secondary: green,
      onSecondary: white,
      secondaryContainer: greenTint,
      onSecondaryContainer: greenDark,
      tertiary: blue,
      onTertiary: white,
      surface: white,
      onSurface: ink,
      onSurfaceVariant: body,
      // White stays white: no green tint washed over raised surfaces.
      surfaceTint: Colors.transparent,
      surfaceContainerLowest: white,
      surfaceContainerLow: white,
      surfaceContainer: white,
      surfaceContainerHigh: white,
      surfaceContainerHighest: const Color(0xFFF2F4F3),
      outline: hairline,
      outlineVariant: hairline,
      error: danger,
      onError: white,
    );

    final roundedCorners = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(_radius),
    );
    const pill = StadiumBorder();
    const buttonText = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: white,
      canvasColor: white,

      dialogTheme: DialogThemeData(
        backgroundColor: white,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: roundedCorners,
        titleTextStyle: const TextStyle(
          color: ink,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: const TextStyle(
          color: body,
          fontSize: 15,
          height: 1.4,
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: green,
          textStyle: buttonText,
          shape: pill,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: green,
          foregroundColor: white,
          disabledBackgroundColor: hairline,
          textStyle: buttonText,
          shape: pill,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: green,
          foregroundColor: white,
          disabledBackgroundColor: hairline,
          surfaceTintColor: Colors.transparent,
          textStyle: buttonText,
          shape: pill,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: green,
          side: const BorderSide(color: green),
          textStyle: buttonText,
          shape: pill,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(highlightColor: greenTint),
      ),

      datePickerTheme: DatePickerThemeData(
        backgroundColor: white,
        surfaceTintColor: Colors.transparent,
        shape: roundedCorners,
        headerBackgroundColor: green,
        headerForegroundColor: white,
        todayForegroundColor: const WidgetStatePropertyAll(green),
        todayBorder: const BorderSide(color: green),
        dayOverlayColor: const WidgetStatePropertyAll(greenTint),
        rangeSelectionBackgroundColor: greenTint,
        cancelButtonStyle: TextButton.styleFrom(foregroundColor: green),
        confirmButtonStyle: TextButton.styleFrom(foregroundColor: green),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: white,
        shape: roundedCorners,
        dialBackgroundColor: greenTint,
        dialHandColor: green,
        hourMinuteColor: greenTint,
        hourMinuteTextColor: greenDark,
        dayPeriodColor: greenTint,
        dayPeriodTextColor: greenDark,
        entryModeIconColor: green,
        cancelButtonStyle: TextButton.styleFrom(foregroundColor: green),
        confirmButtonStyle: TextButton.styleFrom(foregroundColor: green),
      ),

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: white,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: white,
        showDragHandle: false,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      menuTheme: const MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(white),
          surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
      cardTheme: const CardThemeData(
        color: white,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ink,
        contentTextStyle: const TextStyle(color: white),
        actionTextColor: const Color(0xFF7FD3B8),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: green,
        circularTrackColor: Colors.transparent,
        linearTrackColor: greenTint,
        refreshBackgroundColor: white,
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? green : null,
        ),
        checkColor: const WidgetStatePropertyAll(white),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? green : body,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? white : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? green : null,
        ),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: green,
        thumbColor: green,
        inactiveTrackColor: greenTint,
      ),
      chipTheme: const ChipThemeData(
        selectedColor: greenTint,
        checkmarkColor: greenDark,
        surfaceTintColor: Colors.transparent,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? greenTint : white,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.selected) ? greenDark : body,
          ),
          side: const WidgetStatePropertyAll(BorderSide(color: hairline)),
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: green,
        selectionColor: Color(0x551F7A63),
        selectionHandleColor: green,
      ),
      dividerTheme: const DividerThemeData(color: hairline, space: 1),
    );
  }
}
