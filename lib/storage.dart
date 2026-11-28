import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// מצב העבודה הנוכחית – נשמר במכשיר אחרי כל שינוי.
class JobData {
  String name;
  int nextNumber;
  List<FieldPoint> points;
  List<String> descriptions;

  JobData({
    required this.name,
    required this.nextNumber,
    required this.points,
    required this.descriptions,
  });

  static String defaultName() {
    final d = DateTime.now();
    return 'עבודה ${d.day}-${d.month}-${d.year}';
  }

  factory JobData.empty({List<String>? descriptions}) => JobData(
        name: defaultName(),
        nextNumber: 1,
        points: [],
        descriptions: descriptions ?? List.of(defaultDescriptions),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'next': nextNumber,
        'points': points.map((p) => p.toJson()).toList(),
        'desc': descriptions,
      };

  factory JobData.fromJson(Map<String, dynamic> j) => JobData(
        name: j['name'] as String,
        nextNumber: j['next'] as int,
        points: (j['points'] as List)
            .map((e) => FieldPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
        descriptions: (j['desc'] as List).cast<String>(),
      );
}

class JobStorage {
  static const _key = 'field_book_job_v1';

  static Future<JobData> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return JobData.empty();
    try {
      return JobData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return JobData.empty();
    }
  }

  static Future<void> save(JobData job) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(job.toJson()));
  }
}
