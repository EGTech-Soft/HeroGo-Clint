import 'package:flutter/material.dart';
import 'package:tayer/util/app_constants.dart';

ThemeData dark({Color color = const Color(0xFF2E7D32)}) => ThemeData(
  fontFamily: AppConstants.fontFamily,
  primaryColor: color,
  secondaryHeaderColor: const Color(0xFF7CB342),
  disabledColor: const Color(0xFF9AA0A6),
  brightness: Brightness.dark,
  hintColor: const Color(0xFFBDBDBD),
  cardColor: const Color(0xFF262629),
  scaffoldBackgroundColor: const Color(0xFF0F0F10),
  shadowColor: Colors.white.withOpacity(0.03),
  textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.white70)),
  iconTheme: IconThemeData(color: color),
  appBarTheme: AppBarTheme(
    backgroundColor: const Color(0xFF17171A),
    foregroundColor: color,
    elevation: 0,
    iconTheme: IconThemeData(color: color),
    titleTextStyle: TextStyle(
      color: Colors.white70,
      fontSize: 18,
      fontFamily: AppConstants.fontFamily,
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(foregroundColor: color),
  ),
  colorScheme: ColorScheme.dark(
    primary: color,
    secondary: const Color(0xFF7CB342),
    onPrimary: Colors.white,
    onSurface: Colors.white70,
  ).copyWith(surface: const Color(0xFF2F3136), error: const Color(0xFFdd3135)),
  popupMenuTheme: const PopupMenuThemeData(
    color: Color(0xFF2A2A2D),
    surfaceTintColor: Color(0xFF2A2A2D),
  ),
  dialogTheme: const DialogThemeData(surfaceTintColor: Colors.white10),
  floatingActionButtonTheme: FloatingActionButtonThemeData(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(500)),
    backgroundColor: color,
    foregroundColor: Colors.white,
  ),
  bottomAppBarTheme: const BottomAppBarThemeData(
    surfaceTintColor: Colors.black,
    height: 60,
    padding: EdgeInsets.symmetric(vertical: 5),
  ),
  dividerTheme: const DividerThemeData(
    thickness: 0.5,
    color: Color(0xFF8F9498),
  ),
  tabBarTheme: const TabBarThemeData(dividerColor: Colors.transparent),
);
