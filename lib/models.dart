import 'package:flutter/material.dart';

/// קו אחד בסקיצה (מרגע הנגיעה ועד הרמת האצבע).
class Stroke {
  final List<Offset> points;
  final Color color;
  final double width;

  Stroke({required this.color, required this.width, List<Offset>? points})
      : points = points ?? [];

  Stroke copy() => Stroke(color: color, width: width, points: List.of(points));
}

/// נקודה שנרשמה בפנקס.
class FieldPoint {
  final int number;
  final String description;
  final String notes;
  final DateTime createdAt;
  final List<Stroke> sketch;

  FieldPoint({
    required this.number,
    required this.description,
    required this.notes,
    required this.createdAt,
    required this.sketch,
  });
}

/// רשימת תיאורים התחלתית. המשתמש יכול להוסיף תיאורים מהתפריט.
const List<String> defaultDescriptions = [
  'נקודת ביקורת',
  'נקודת גובה',
  'פינת בניין',
  'קיר',
  'גדר',
  'שער',
  'עמוד חשמל',
  'עמוד תאורה',
  'שוחת ביוב',
  'שוחת ניקוז',
  'ברז כיבוי',
  'אבן שפה',
  'מדרכה',
  'כביש',
  'עץ',
];
