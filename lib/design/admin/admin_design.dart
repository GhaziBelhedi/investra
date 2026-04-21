import 'package:flutter/material.dart';

class AdminDesign {
  // Investra Admin - Iron & Indigo Theme
  static const bg = Color(0xFFF1F5F9); // Slate 100
  static const surface = Color(0xFFFFFFFF); // White
  static const card = Color(0xFFFFFFFF);
  static const border = Color(0xFFE2E8F0); // Slate 200
  
  static const primary = Color(0xFF4F46E5); // Indigo 600
  static const primarySoft = Color(0xFF818CF8); // Indigo 400
  static const indigoLight = Color(0xFFEEF2FF); // Indigo 50
  
  static const green = Color(0xFF10B981); // Emerald 500
  static const red = Color(0xFFEF4444); // Red 500
  static const amber = Color(0xFFF59E0B); // Amber 500
  
  static const textDark = Color(0xFF0F172A); // Slate 900
  static const textMuted = Color(0xFF64748B); // Slate 500
  
  static const white = Colors.white;
  
  // Refined shadows
  static List<BoxShadow> shadow = [
    BoxShadow(
      color: const Color(0xFF0F172A).withOpacity(0.05),
      blurRadius: 10,
      offset: const Offset(0, 4),
    ),
  ];
}
