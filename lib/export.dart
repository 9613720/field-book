import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import 'models.dart';
import 'sketch_pad.dart';

/// שם קובץ בטוח (משאיר עברית, מחליף תווים אסורים ורווחים).
String safeFileName(String s) {
  final r = s.trim().replaceAll(RegExp(r'[\\/:*?"<>|\s]+'), '_');
  return r.isEmpty ? 'field_book' : r;
}

String _csvCell(String v) {
  if (v.contains(',') || v.contains('"') || v.contains('\n')) {
    return '"${v.replaceAll('"', '""')}"';
  }
  return v;
}

String _two(int n) => n.toString().padLeft(2, '0');

/// בונה את קבצי הייצוא: טבלת CSV ותמונת PNG לכל נקודה עם סקיצה.
Future<List<XFile>> buildExportFiles(
    String jobName, List<FieldPoint> points) async {
  final base = safeFileName(jobName);
  final sorted = List.of(points)..sort((a, b) => a.number.compareTo(b.number));
  final files = <XFile>[];

  // BOM כדי שאקסל יציג עברית נכון
  final csv = StringBuffer('﻿');
  csv.write('מספר,תיאור,הערות,תאריך,שעה,סקיצה\r\n');
  for (final p in sorted) {
    final t = p.createdAt;
    final sketchName = p.sketch.isEmpty ? '' : '${base}_P${p.number}.png';
    csv.write([
      '${p.number}',
      _csvCell(p.description),
      _csvCell(p.notes),
      '${_two(t.day)}/${_two(t.month)}/${t.year}',
      '${_two(t.hour)}:${_two(t.minute)}',
      sketchName,
    ].join(','));
    csv.write('\r\n');
  }
  files.add(XFile.fromData(
    Uint8List.fromList(utf8.encode(csv.toString())),
    name: '$base.csv',
    mimeType: 'text/csv',
  ));

  for (final p in sorted) {
    if (p.sketch.isEmpty) continue;
    files.add(XFile.fromData(
      await renderSketchPng(p),
      name: '${base}_P${p.number}.png',
      mimeType: 'image/png',
    ));
  }
  return files;
}

/// מצייר את הסקיצה של נקודה לתמונת PNG, עם כותרת מספר ותיאור.
Future<Uint8List> renderSketchPng(FieldPoint p) async {
  var minX = double.infinity, minY = double.infinity;
  var maxX = -double.infinity, maxY = -double.infinity;
  for (final s in p.sketch) {
    for (final o in s.points) {
      minX = math.min(minX, o.dx - s.width);
      minY = math.min(minY, o.dy - s.width);
      maxX = math.max(maxX, o.dx + s.width);
      maxY = math.max(maxY, o.dy + s.width);
    }
  }
  const pad = 30.0, header = 56.0, scale = 2.0;
  final w = math.max(maxX - minX + pad * 2, 360.0);
  final h = maxY - minY + pad * 2 + header;

  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec);
  canvas.scale(scale);
  canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = Colors.white);

  final title = p.notes.isEmpty
      ? 'נקודה ${p.number} – ${p.description}'
      : 'נקודה ${p.number} – ${p.description} (${p.notes})';
  final tp = TextPainter(
    text: TextSpan(
      text: title,
      style: const TextStyle(color: Colors.black, fontSize: 20),
    ),
    textDirection: TextDirection.rtl,
    maxLines: 2,
    ellipsis: '…',
  )..layout(maxWidth: w - 20);
  tp.paint(canvas, Offset(w - 10 - tp.width, 12));
  canvas.drawLine(
    Offset(10, header - 6),
    Offset(w - 10, header - 6),
    Paint()
      ..color = Colors.black26
      ..strokeWidth = 1,
  );

  // מרכוז הסקיצה לרוחב התמונה
  final dx = (w - (maxX - minX)) / 2 - minX;
  canvas.translate(dx, header + pad - minY);
  paintStrokes(canvas, p.sketch);

  final img = await rec
      .endRecording()
      .toImage((w * scale).ceil(), (h * scale).ceil());
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}
