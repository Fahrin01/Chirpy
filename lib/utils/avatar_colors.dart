import 'package:flutter/material.dart';

class AvatarColors {
  AvatarColors._();

  static const List<Color> _palette = [
    Color(0xFFE53935),
    Color(0xFF8E24AA),
    Color(0xFF3949AB),
    Color(0xFF039BE5),
    Color(0xFF00897B),
    Color(0xFF43A047),
    Color(0xFFFB8C00),
    Color(0xFFD81B60),
    Color(0xFF6D4C41),
    Color(0xFF5E35B1),
    Color(0xFF00ACC1),
    Color(0xFF7CB342),
  ];

  static Color forUser(String id) {
    if (id.isEmpty) return _palette[0];
    final hash = id.codeUnits.fold<int>(0, (sum, code) => sum + code);
    return _palette[hash % _palette.length];
  }
}
