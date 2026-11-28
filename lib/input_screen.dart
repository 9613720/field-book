import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'export.dart';
import 'models.dart';
import 'sketch_pad.dart';
import 'storage.dart';

/// מסך הקלט: חלק אלפאנומרי + חלק גרפי.
class InputScreen extends StatefulWidget {
  const InputScreen({super.key});

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  static const String _addKey = '__add_new__';

  JobData _job = JobData.empty();
  bool _loaded = false;
  String? _description;
  final _notes = TextEditingController();
  final _sketch = SketchController();

  int get _number => _job.nextNumber;
  set _number(int v) => _job.nextNumber = v;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final job = await JobStorage.load();
    if (!mounted) return;
    setState(() {
      _job = job;
      _loaded = true;
    });
  }

  void _persist() => JobStorage.save(_job);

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

  // ---------- נקודות ----------

  void _save() {
    if (_description == null) {
      _toast('יש לבחור תיאור נקודה');
      return;
    }
    if (_job.points.any((p) => p.number == _number)) {
      _toast('נקודה $_number כבר קיימת');
      return;
    }
    final saved = _number;
    _job.points.add(FieldPoint(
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
    _persist();
    FocusScope.of(context).unfocus();
    _toast('נקודה $saved נשמרה');
  }

  void _setNumber(int v) {
    if (v < 1) return;
    setState(() => _number = v);
    _persist();
  }

  Future<String?> _askText(String title, {String initial = '', bool digits = false}) async {
    final ctrl = TextEditingController(text: initial);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: digits ? TextInputType.number : TextInputType.text,
          inputFormatters:
              digits ? [FilteringTextInputFormatter.digitsOnly] : null,
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ביטול'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text('אישור'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (!mounted || result == null || result.isEmpty) return null;
    return result;
  }

  Future<void> _editNumber() async {
    final r = await _askText('מספר נקודה', initial: '$_number', digits: true);
    final n = int.tryParse(r ?? '');
    if (n != null) _setNumber(n);
  }

  Future<void> _addDescription() async {
    final r = await _askText('תיאור חדש');
    if (r == null) return;
    setState(() {
      if (!_job.descriptions.contains(r)) _job.descriptions.add(r);
      _description = r;
    });
    _persist();
  }

  Future<bool> _confirm(String title, String body, String ok) async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('ביטול'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ok),
          ),
        ],
      ),
    );
    return r ?? false;
  }

  // ---------- עבודה ----------

  Future<void> _renameJob() async {
    final r = await _askText('שם העבודה', initial: _job.name);
    if (r == null) return;
    setState(() => _job.name = r);
    _persist();
  }

  /// מכין קבצים ואז פותח את תפריט השיתוף (מייל / וואטסאפ / קבצים).
  Future<void> _export() async {
    if (_job.points.isEmpty) {
      _toast('אין נקודות לייצוא');
      return;
    }
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const AlertDialog(
        content: Row(children: [
          CircularProgressIndicator(),
          SizedBox(width: 16),
          Text('מכין קבצים...'),
        ]),
      ),
    );
    List<XFile> files;
    try {
      files = await buildExportFiles(_job.name, _job.points);
    } catch (e) {
      if (mounted) {
        Navigator.pop(context);
        _toast('שגיאה בהכנת הקבצים: $e');
      }
      return;
    }
    if (!mounted) return;
    Navigator.pop(context);
    final images = files.length - 1;
    // שלב נפרד: באייפון השיתוף חייב לצאת ישירות מלחיצה של המשתמש
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('הקבצים מוכנים'),
        content: Text('טבלת נקודות (CSV)'
            '${images > 0 ? ' ו-$images תמונות סקיצה' : ''}.\n'
            'בחלון הבא בחר מייל, וואטסאפ או "שמור בקבצים".'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ביטול'),
          ),
          FilledButton.icon(
            icon: const Icon(Icons.ios_share),
            label: const Text('שלח'),
            onPressed: () {
              Navigator.pop(ctx);
              Share.shareXFiles(files, subject: 'פנקס שדה – ${_job.name}')
                  .catchError((Object e) {
                if (mounted) _toast('השיתוף נכשל: $e');
                return const ShareResult('', ShareResultStatus.unavailable);
              });
            },
          ),
        ],
      ),
    );
  }

  Future<void> _newJob() async {
    if (_job.points.isNotEmpty) {
      final ok = await _confirm(
        'סיום עבודה',
        'העבודה "${_job.name}" כוללת ${_job.points.length} נקודות.\n'
            'ודא שייצאת ושלחת אותה – הנקודות יימחקו מהמכשיר.',
        'סיים והתחל חדשה',
      );
      if (!ok) return;
    }
    final name = await _askText('שם העבודה החדשה', initial: JobData.defaultName());
    if (name == null) return;
    setState(() {
      _job = JobData.empty(descriptions: _job.descriptions)..name = name;
      _description = null;
      _notes.clear();
    });
    _sketch.clear();
    _persist();
    _toast('עבודה חדשה: $name');
  }

  void _showPoints() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          if (_job.points.isEmpty) {
            return const SizedBox(
              height: 120,
              child: Center(child: Text('עדיין לא נשמרו נקודות')),
            );
          }
          final list = List.of(_job.points)
            ..sort((a, b) => b.number.compareTo(a.number));
          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.6,
            child: ListView.separated(
              itemCount: list.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final p = list[i];
                final t = '${p.createdAt.hour.toString().padLeft(2, '0')}:'
                    '${p.createdAt.minute.toString().padLeft(2, '0')}';
                return ListTile(
                  leading: CircleAvatar(child: Text('${p.number}')),
                  title: Text(p.description),
                  subtitle: Text([
                    t,
                    if (p.sketch.isNotEmpty) 'סקיצה',
                    if (p.notes.isNotEmpty) p.notes,
                  ].join(' · ')),
                  trailing: IconButton(
                    tooltip: 'מחק נקודה',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final ok = await _confirm(
                          'מחיקת נקודה', 'למחוק את נקודה ${p.number}?', 'מחק');
                      if (!ok) return;
                      setState(() => _job.points.remove(p));
                      setSheet(() {});
                      _persist();
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  // ---------- תצוגה ----------

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      // המקלדת עולה מעל משטח הציור ולא מכווצת את המסך
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: InkWell(
          onTap: _renameJob,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('פנקס שדה', style: TextStyle(fontSize: 18)),
              Text(_job.name,
                  style: Theme.of(context).textTheme.bodySmall,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: _showPoints,
            icon: const Icon(Icons.list_alt),
            label: Text('${_job.points.length}'),
          ),
          IconButton(
            tooltip: 'ייצוא ושליחה',
            onPressed: _export,
            icon: const Icon(Icons.ios_share),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              switch (v) {
                case 'export':
                  _export();
                case 'rename':
                  _renameJob();
                case 'new':
                  _newJob();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: Icon(Icons.ios_share),
                  title: Text('ייצוא ושליחה'),
                ),
              ),
              PopupMenuItem(
                value: 'rename',
                child: ListTile(
                  leading: Icon(Icons.edit),
                  title: Text('שינוי שם עבודה'),
                ),
              ),
              PopupMenuItem(
                value: 'new',
                child: ListTile(
                  leading: Icon(Icons.flag),
                  title: Text('סיום עבודה / עבודה חדשה'),
                ),
              ),
            ],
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
                onPressed: _number > 1 ? () => _setNumber(_number - 1) : null,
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
                onPressed: () => _setNumber(_number + 1),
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
              for (final d in _job.descriptions)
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
                  onPressed: () => _sketch
                      .setWidth(_sketch.width >= 6 ? 2 : _sketch.width + 2),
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
