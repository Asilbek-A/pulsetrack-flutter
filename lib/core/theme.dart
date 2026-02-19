import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// WHOOP-style dark theme
/// Background: pure black (#000000)
/// Card surface: #1A1A1A / #111111
/// Accent: teal-cyan (#00F19B for recovery green, #00B4D8 for strain blue)
ThemeData buildAppTheme() {
  final baseTheme = ThemeData.dark();

  return baseTheme.copyWith(
    scaffoldBackgroundColor: const Color(0xFF000000),
    colorScheme: baseTheme.colorScheme.copyWith(
      primary: const Color(0xFF00E0FF),
      secondary: const Color(0xFF00E0FF),
      surface: const Color(0xFF10141A),
    ),
    textTheme: GoogleFonts.interTextTheme(baseTheme.textTheme)
        .apply(bodyColor: Colors.white, displayColor: Colors.white),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Color(0xFF000000),
      selectedItemColor: Colors.white,
      unselectedItemColor: Color(0xFF666666),
      showUnselectedLabels: true,
      type: BottomNavigationBarType.fixed,
    ),
    cardColor: const Color(0xFF10141A),
    dividerColor: const Color(0xFF1A1A1A),
    splashColor: Colors.white10,
    highlightColor: Colors.white10,
  );
}


