import 'package:flutter/material.dart';

/// קו אחד בסקיצה (מרגע הנגיעה ועד הרמת האצבע).
class Stroke {
  final List<Offset> points;
  final Color color;
  final double width;

  Stroke({required this.color, required this.width, List<Offset>? points})
      : points = points ?? [];

  Stroke copy() => Stroke(color: color, width: width, points: List.of(points));

  Map<String, dynamic> toJson() => {
        'c': color.toARGB32(),
        'w': width,
        'p': [
          for (final o in points) ...[
            (o.dx * 10).roundToDouble() / 10,
            (o.dy * 10).roundToDouble() / 10,
          ]
        ],
      };

  factory Stroke.fromJson(Map<String, dynamic> j) {
    final flat = (j['p'] as List).map((e) => (e as num).toDouble()).toList();
    return Stroke(
      color: Color(j['c'] as int),
      width: (j['w'] as num).toDouble(),
      points: [
        for (var i = 0; i + 1 < flat.length; i += 2) Offset(flat[i], flat[i + 1])
      ],
    );
  }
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

  Map<String, dynamic> toJson() => {
        'n': number,
        'd': description,
        'r': notes,
        't': createdAt.toIso8601String(),
        's': sketch.map((s) => s.toJson()).toList(),
      };

  factory FieldPoint.fromJson(Map<String, dynamic> j) => FieldPoint(
        number: j['n'] as int,
        description: j['d'] as String,
        notes: (j['r'] as String?) ?? '',
        createdAt: DateTime.parse(j['t'] as String),
        sketch: ((j['s'] as List?) ?? [])
            .map((e) => Stroke.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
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
