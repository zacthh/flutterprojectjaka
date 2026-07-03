import 'dart:ui';

import 'package:flutter/material.dart';

/// Centralized theme for the app — Glassmorphism style.
///
/// HOW TO USE:
/// 1. Copy this file into your project, e.g. lib/theme/app_theme.dart
/// 2. In main.dart, import it and set:
///      MaterialApp(
///        theme: AppTheme.light,
///        // ...
///      )
/// 3. Wrap auth/form screens with GlassBackground, then put the form
///    inside a GlassCard. Do NOT delete or rename existing
///    widgets/controllers — this file only defines colors/shapes/reusable
///    UI wrappers. It does not touch any business logic.
class AppTheme {
  AppTheme._();

  // ---- Brand colors (based on the current navy blue look) ----
  static const Color primaryDark = Color(0xFF16215B); // deep navy
  static const Color primary = Color(0xFF1E3A8A); // main blue
  static const Color primaryLight = Color(0xFF3B5BC4); // lighter accent blue
  static const Color background = Color(0xFFF5F6FA); // near-white card bg
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color inputFill = Color(0xFFF2F3F7);
  static const Color error = Color(0xFFE53935);

  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [primaryDark, primary],
  );

  static const LinearGradient buttonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [primaryDark, primary],
  );

  // ---- ThemeData ----
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: primaryLight,
        error: error,
        surface: surface,
      ),
      fontFamily: 'Poppins', // remove/replace if font not added to pubspec

      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        bodyMedium: TextStyle(fontSize: 14, color: textSecondary),
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),

      // Rounded, filled text fields (matches Register/Login screens)
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: error, width: 1.2),
        ),
        hintStyle: const TextStyle(color: textSecondary),
        prefixIconColor: primary,
      ),

      // Rounded gradient-style primary button
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 54),
          elevation: 4,
          shadowColor: primary.withValues(alpha: 0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),

      cardTheme: CardThemeData(
        color: surface,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),

      dropdownMenuTheme: DropdownMenuThemeData(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: inputFill,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),

      dividerTheme: const DividerThemeData(
        color: Color(0xFFE5E7EB),
        thickness: 1,
      ),
    );
  }
}

/// Gradient background with soft blurred "blobs" — put this as the
/// outermost widget of a screen's body, behind everything else.
/// Example:
///   Scaffold(
///     body: GlassBackground(
///       child: SafeArea(child: ...existing content...),
///     ),
///   )
class GlassBackground extends StatelessWidget {
  final Widget child;
  const GlassBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!isDark) {
      return Container(
        color: const Color(0xFFF4F5F7), // Abu sangat muda, no gradient
        child: child,
      );
    }

    // Vibrant colors for liquid blobs in dark mode
    final blobColor1 = const Color(0xFF4F46E5).withValues(alpha: 0.18); // Indigo
    final blobColor2 = const Color(0xFFD946EF).withValues(alpha: 0.15); // Fuchsia
    final blobColor3 = const Color(0xFF06B6D4).withValues(alpha: 0.15); // Cyan

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0F172A),
            Color(0xFF030712),
          ], // Slate 900 to Gray 955
        ),
      ),
      child: Stack(
        children: [
          // Top-right glowing blob
          Positioned(top: -120, right: -100, child: _blob(350, blobColor1)),
          // Bottom-left glowing blob
          Positioned(bottom: -100, left: -80, child: _blob(300, blobColor2)),
          // Middle-right glowing blob
          Positioned(top: 280, right: -120, child: _blob(220, blobColor3)),
          // Backdrop blur to smooth blobs into auroras
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 70, sigmaY: 70),
              child: const SizedBox.shrink(),
            ),
          ),
          child,
        ],
      ),
    );
  }

  Widget _blob(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}

/// Frosted glass card — use this to wrap existing form widgets on
/// Login/Register screens instead of rewriting their internals.
/// Must be used on top of a colored/gradient background (e.g. inside
/// GlassBackground) for the blur effect to be visible.
/// Example:
///   GlassCard(child: Column(children: [ ...existing form fields... ]))
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(22),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!isDark) {
      return Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: const Color(0xFFE2E4E9),
            width: 0.5,
          ),
        ),
        child: child,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          width: double.infinity,
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Frosted glass icon badge (for lock/user icons above a form).
class GlassIconBadge extends StatelessWidget {
  final IconData icon;
  const GlassIconBadge({super.key, required this.icon});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final containerColor = isDark ? Colors.white.withValues(alpha: 0.18) : Colors.black.withValues(alpha: 0.05);
    final borderColor = isDark ? Colors.white.withValues(alpha: 0.3) : Colors.black.withValues(alpha: 0.1);

    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: containerColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Icon(icon, color: iconColor, size: 22),
    );
  }
}

/// Glass-style text field decoration — pass into an existing TextField's
/// `decoration:` param without touching its controller/validator/onChanged.
/// Example:
///   TextField(
///     controller: emailController, // unchanged
///     decoration: AppTheme.glassInputDecoration('Email'),
///   )
class GlassInput {
  static InputDecoration decoration(String hint, {Widget? prefixIcon, Widget? suffixIcon, BuildContext? context}) {
    final isDark = context == null || Theme.of(context).brightness == Brightness.dark;
    final hintColor = isDark ? Colors.white70 : const Color(0xFF475569);
    final fillColor = isDark ? Colors.white.withValues(alpha: 0.12) : Colors.black.withValues(alpha: 0.05);
    final borderColor = isDark ? Colors.white.withValues(alpha: 0.25) : Colors.black.withValues(alpha: 0.15);
    final focusBorderColor = isDark ? Colors.white : const Color(0xFF6366F1);

    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(color: hintColor, fontSize: 13),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: fillColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: focusBorderColor, width: 1.2),
      ),
    );
  }
}

/// Solid white pill button used on top of glass cards for strong contrast.
/// Wrap around an existing onPressed callback — don't change the callback.
/// Example:
///   GlassPrimaryButton(label: 'Login', onPressed: _login)
class GlassPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isSecondary;

  const GlassPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isSecondary = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final gradient = isSecondary
        ? LinearGradient(
            colors: isDark
                ? [
                    Colors.white.withValues(alpha: 0.06),
                    Colors.white.withValues(alpha: 0.12),
                  ]
                : [
                    Colors.white.withValues(alpha: 0.3),
                    Colors.white.withValues(alpha: 0.5),
                  ],
          )
        : const LinearGradient(
            colors: [
              Color(0xFF6366F1), // Indigo
              Color(0xFF4F46E5), // Deep Indigo
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          );

    final border = isSecondary
        ? Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.15)
                : Colors.white.withValues(alpha: 0.4),
            width: 1,
          )
        : Border.all(
            color: const Color(0xFF818CF8).withValues(alpha: 0.25),
            width: 1,
          );

    final textColor = isSecondary
        ? (isDark ? Colors.white : AppTheme.primaryDark)
        : Colors.white;

    final shadowColor = isSecondary
        ? Colors.transparent
        : const Color(0xFF4F46E5).withValues(alpha: 0.3);

    return Container(
      width: double.infinity,
      height: 50,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(16),
        border: border,
        boxShadow: isSecondary
            ? []
            : [
                BoxShadow(
                  color: shadowColor,
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          splashColor: Colors.white.withValues(alpha: 0.15),
          highlightColor: Colors.white.withValues(alpha: 0.05),
          child: Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: textColor, size: 18),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: textColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
