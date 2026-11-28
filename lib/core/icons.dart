import 'package:flutter/material.dart';

const Map<String, IconData> kIcons = {
  'restaurant': Icons.restaurant,
  'car': Icons.directions_car,
  'bag': Icons.shopping_bag,
  'game': Icons.sports_esports,
  'bill': Icons.receipt_long,
  'more': Icons.more_horiz,
  'work': Icons.work_outline,
  'gift': Icons.card_giftcard,
  'laptop': Icons.laptop_mac,
  'trend': Icons.trending_up,
  'home': Icons.home_outlined,
  'health': Icons.favorite_border,
  'school': Icons.school_outlined,
  'coffee': Icons.local_cafe_outlined,
  'flight': Icons.flight_takeoff,
  'phone': Icons.smartphone,
  'pets': Icons.pets,
  'fitness': Icons.fitness_center,
  'movie': Icons.movie_outlined,
  'savings': Icons.savings_outlined,
};

IconData iconFor(String key) => kIcons[key] ?? Icons.more_horiz;

const List<int> kCategoryColors = [
  0xFFF59E0B, 0xFF3B82F6, 0xFF8B5CF6, 0xFFEC4899, 0xFF14B8A6,
  0xFF9CA3AF, 0xFF10B981, 0xFFEF4444, 0xFF6366F1, 0xFF84CC16,
  0xFFF97316, 0xFF06B6D4,
];
