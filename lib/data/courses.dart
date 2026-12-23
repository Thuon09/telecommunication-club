import 'package:flutter/material.dart';

import '../theme.dart';

const List<String> courseCategories = [
  'Wireless Communications',
  'Fiber Optics',
  'RF & Antennas',
  'Satellite',
  'VoIP & Networking',
  'Security',
];

const List<String> courseLevels = ['Beginner', 'Intermediate', 'Advanced'];

const Map<String, IconData> courseCategoryIcons = {
  'Wireless Communications': Icons.cell_tower_rounded,
  'Fiber Optics': Icons.cable_rounded,
  'RF & Antennas': Icons.settings_input_antenna_rounded,
  'Satellite': Icons.satellite_alt_rounded,
  'VoIP & Networking': Icons.phone_in_talk_rounded,
  'Security': Icons.shield_outlined,
};

const Map<String, Color> courseCategoryColors = {
  'Wireless Communications': AppColors.primary,
  'Fiber Optics': Color(0xFF4F46E5),
  'RF & Antennas': Color(0xFFE07A1F),
  'Satellite': Color(0xFF7C3AED),
  'VoIP & Networking': Color(0xFF0E9F7E),
  'Security': Color(0xFFD6455D),
};

IconData categoryIcon(String category) =>
    courseCategoryIcons[category] ?? Icons.school_outlined;

Color categoryColor(String category) =>
    courseCategoryColors[category] ?? AppColors.primary;
