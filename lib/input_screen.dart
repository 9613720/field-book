import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models.dart';
import 'sketch_pad.dart';

/// מסך הקלט: חלק אלפאנומרי + חלק גרפי.
class InputScreen extends StatefulWidget {
  const InputScreen({super.key});

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  static const String _addKey = '__add_new__';

  int _number = 1;
  String? _description;
  final _notes = TextEditingController();
  final _sketch = SketchController();
  final List<String> _descriptions = List.of(defaultDescriptions);
  final List<FieldPoint> _points = [];

  @override
  void dispose() {
    _notes.dispose();
    _sketch.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 2),
      ));
  }

  // ---------- פעולות ----------

  void _save() {
    if (_description == null) {
      _toast('יש לבחור תיאור נקודה');
      return;
    }
    if (_points.any((p) => p.number == _number)) {
      _toast('נקודה $_number כבר קיימת');
      return;
    }
    final saved = _number;
    _points.add(FieldPoint(
      number: _number,
      description: _description!,
      notes: _notes.text.trim(),
      createdAt: DateTime.now(),
      sketch: _sketch.snapshot(),
    ));
    setState(() {
      _number++;
      _notes.clear();
      // התיאור נשאר – בדרך כלל מודדים כמה נקודות מאותו סוג ברצף
    });
    _sketch.clear();
    FocusScope.of(context).unfocus();
    _toast('נקודה $saved נשמרה');
  }

  Future<void> _editNumber() async {
    final ctrl = TextEditingController(text: '$_number');
    final result = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('מספר נקודה'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ביטול'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text)),
            child: const Text('אישור'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (!mounted) return;
    if (result != null && result > 0) setState(() => _number = result);
  }

  Future<void> _addDescription() async {
    final ctrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('תיאור חדש'),
        content: TextField(controller: ctrl, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ביטול'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('הוסף'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (!mounted || result == null || result.isEmpty) return;
    setState(() {
      if (!_descriptions.contains(result)) _descriptions.add(result);
      _description = result;
    });
  }

  void _showPoints() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        if (_points.isEmpty) {
          return const SizedBox(
            height: 120,
            child: Center(child: Text('עדיין לא נשמרו נקודות')),
          );
        }
        final list = _points.reversed.toList();
        return ListView.separated(
          itemCount: list.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final p = list[i];
            final t = '${p.createdAt.hour.toString().padLeft(2, '0')}:'
                '${p.createdAt.minute.toString().padLeft(2, '0')}';
            return ListTile(
              leading: CircleAvatar(child: Text('${p.number}')),
              title: Text(p.description),
              subtitle: p.notes.isEmpty ? null : Text(p.notes),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (p.sketch.isNotEmpty)
                    const Icon(Icons.gesture, size: 18),
                  const SizedBox(width: 8),
                  Text(t),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // ---------- תצוגה ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // המקלדת עולה מעל משטח הציור ולא מכווצת את המסך
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('פנקס שדה'),
        actions: [
          TextButton.icon(
            onPressed: _showPoints,
            icon: const Icon(Icons.list_alt),
            label: Text('${_points.length} נקודות'),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            final landscape = c.maxWidth > c.maxHeight;
            final data = _buildDataPanel();
            final sketch = _buildSketchPanel();
            if (landscape) {
              return Row(
                children: [
                  SizedBox(
                    width: c.maxWidth * 0.38,
                    child: SingleChildScrollView(child: data),
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: sketch),
                ],
              );
            }
            return Column(
              children: [
                data,
                const Divider(height: 1),
                Expanded(child: sketch),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildDataPanel() {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // נומרטור
          Row(
            children: [
              Text('נקודה', style: theme.textTheme.titleMedium),
              const Spacer(),
              IconButton.outlined(
                onPressed: _number > 1 ? () => setState(() => _number--) : null,
                icon: const Icon(Icons.remove),
              ),
              InkWell(
                onTap: _editNumber,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  constraints: const BoxConstraints(minWidth: 96),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  alignment: Alignment.center,
                  child: Text(
                    '$_number',
                    style: theme.textTheme.headlineMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              IconButton.outlined(
                onPressed: () => setState(() => _number++),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // תיאור – popup menu
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == _addKey) {
                _addDescription();
              } else {
                setState(() => _description = v);
              }
            },
            itemBuilder: (ctx) => <PopupMenuEntry<String>>[
              for (final d in _descriptions)
                CheckedPopupMenuItem<String>(
                  value: d,
                  checked: d == _description,
                  child: Text(d),
                ),
              const PopupMenuDivider(),
              const PopupMenuItem<String>(
                value: _addKey,
                child: Row(
                  children: [
                    Icon(Icons.add),
                    SizedBox(width: 8),
                    Text('תיאור חדש...'),
                  ],
                ),
              ),
            ],
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'תיאור',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.arrow_drop_down),
              ),
              child: Text(
                _description ?? 'בחר תיאור',
                style: _description == null
                    ? TextStyle(color: theme.hintColor)
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // הערות
          TextField(
            controller: _notes,
            minLines: 1,
            maxLines: 3,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(
              labelText: 'הערות',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),

          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save),
            label: const Text('שמור נקודה'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSketchPanel() {
    const colors = [Colors.black, Colors.red, Colors.blue, Colors.green];
    return Column(
      children: [
        ListenableBuilder(
          listenable: _sketch,
          builder: (context, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                for (final c in colors)
                  GestureDetector(
                    onTap: () => _sketch.setColor(c),
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _sketch.color == c
                              ? Colors.amber
                              : Colors.black12,
                          width: _sketch.color == c ? 3 : 1,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'עובי קו',
                  onPressed: () =>
                      _sketch.setWidth(_sketch.width >= 6 ? 2 : _sketch.width + 2),
                  icon: Icon(Icons.line_weight, size: 14 + _sketch.width * 2),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'בטל קו אחרון',
                  onPressed: _sketch.isEmpty ? null : _sketch.undo,
                  icon: const Icon(Icons.undo),
                ),
                IconButton(
                  tooltip: 'נקה סקיצה',
                  onPressed: _sketch.isEmpty ? null : _sketch.clear,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.black26),
              borderRadius: BorderRadius.circular(6),
            ),
            clipBehavior: Clip.antiAlias,
            child: SketchPad(controller: _sketch),
          ),
        ),
      ],
    );
  }
}
