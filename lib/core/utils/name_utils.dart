import 'package:flutter/material.dart';

/// Helpers for names and generated placeholder colors.
class NameUtils {
  NameUtils._();

  static const List<List<Color>> _gradients = <List<Color>>[
    <Color>[Color(0xFFF6C5BE), Color(0xFFFBD9D3)],
    <Color>[Color(0xFFD7CBE6), Color(0xFFE8DDF2)],
    <Color>[Color(0xFFFFE0D1), Color(0xFFFFF0E4)],
    <Color>[Color(0xFFCBE4F6), Color(0xFFE1F0FA)],
    <Color>[Color(0xFFD9EFD9), Color(0xFFEAF7EA)],
    <Color>[Color(0xFFFBE3B8), Color(0xFFFFF1D6)],
  ];

  static String firstName(String fullName) {
    final List<String> parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    return parts.isEmpty ? 'Someone' : parts.first;
  }

  static String initials(String fullName) {
    final List<String> parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((String p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }

  static List<Color> gradientFor(String seed) {
    if (seed.isEmpty) return _gradients.first;
    final int hash = seed.codeUnits.fold<int>(0, (int a, int b) => a + b);
    return _gradients[hash % _gradients.length];
  }
}
