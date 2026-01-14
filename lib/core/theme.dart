import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

ThemeData buildAppTheme() {
  final baseTheme = ThemeData.dark();

  return baseTheme.copyWith(
    scaffoldBackgroundColor: const Color(0xFF050813),
    colorScheme: baseTheme.colorScheme.copyWith(
      primary: const Color(0xFF00E0FF),
      secondary: const Color(0xFF00E0FF),
    ),
    textTheme: GoogleFonts.interTextTheme(baseTheme.textTheme)
        .apply(bodyColor: Colors.white, displayColor: Colors.white),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Color(0xFF050813),
      selectedItemColor: Color(0xFF00E0FF),
      unselectedItemColor: Colors.grey,
      showUnselectedLabels: true,
      type: BottomNavigationBarType.fixed,
    ),
    cardColor: const Color(0xFF0B1020),
  );
}


