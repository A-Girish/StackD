import 'package:material_ui/material_ui.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'util.dart';

Future<void> showEntrySheet(BuildContext context, AppStore s, {Entry? edit}) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EntrySheet(s, edit),
    );

Future<String?> showCatSheet(BuildContext context, AppStore s) => showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CatSheet(s),
    );

Widget _sheetShell(BuildContext context, Pal p, List<Widget> children) => Container(
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.ink, width: 2.5),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)),
    );

Widget _sheetHeader(BuildContext context, Pal p, String title) => Row(children: [
      SqBtn('‹', () => Navigator.pop(context)),
      const SizedBox(width: 12),
      Text(title, style: heavy(p.ink, 26)),
    ]);

class _EntrySheet extends StatefulWidget {
  final AppStore s;
  final Entry? edit;
  const _EntrySheet(this.s, this.edit);
  @override
  State<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<_EntrySheet> {
  late final TextEditingController amtC, noteC;
  late String cat, sub;
  late DateTime date;
  String err = '';
  AppStore get s => widget.s;

  @override
  void initState() {
    super.initState();
    final e = widget.edit;
    amtC = TextEditingController(text: e == null ? '' : (e.amt == e.amt.roundToDouble() ? e.amt.toStringAsFixed(0) : e.amt.toString()));
    noteC = TextEditingController(text: e?.note ?? '');
    cat = e?.cat ?? s.filter ?? 'food';
    sub = e?.sub ?? '';
    date = e != null ? DateTime.parse(e.date) : (ym(s.view) == ym(DateTime.now()) ? DateTime.now() : s.view);
  }

  @override
  void dispose() {
    amtC.dispose();
    noteC.dispose();
    super.dispose();
  }

  double? get _amt => double.tryParse(amtC.text.trim());

  void _save() {
    final a = _amt;
    if (a == null || a <= 0) { setState(() => err = 'Enter an amount greater than 0.'); return; }
    final e = Entry(id: widget.edit?.id ?? s.newId(), amt: a, cat: cat, sub: sub, note: noteC.text.trim(), date: ymd(date));
    widget.edit == null ? s.addEntry(e) : s.updateEntry(e);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final subs = AppStore.subsFor(cat);
    return _sheetShell(context, p, [
      _sheetHeader(context, p, widget.edit == null ? 'Add entry.' : 'Edit entry.'),
      if (s.quick.isNotEmpty) ...[
        const SizedBox(height: 14),
        Wrap(spacing: 9, runSpacing: 9, children: [
          for (final q in s.quick)
            Chip2('${s.cat(q.cat).icon} ${q.note.isEmpty ? s.cat(q.cat).name : q.note} ${inr(q.amt)}', false, () {
              setState(() {
                cat = q.cat;
                sub = q.sub;
                amtC.text = q.amt == q.amt.roundToDouble() ? q.amt.toStringAsFixed(0) : q.amt.toString();
                noteC.text = q.note;
              });
            }),
        ]),
      ],
      const Label('Amount (₹)'),
      TextField(
        controller: amtC, autofocus: widget.edit == null,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: heavy(p.ink, 26), decoration: inputDeco(p, '0'),
      ),
      const Label('Category'),
      Wrap(spacing: 9, runSpacing: 9, children: [
        for (final c in s.cats) Chip2('${c.icon} ${c.name}', cat == c.id, () => setState(() { cat = c.id; sub = ''; })),
        Chip2('＋ New', false, () async {
          final id = await showCatSheet(context, s);
          if (!mounted) return;
          setState(() {
            if (id != null) { cat = id; sub = ''; }
            if (!s.cats.any((c) => c.id == cat)) cat = 'food';
          });
        }),
      ]),
      if (subs.isNotEmpty) ...[
        const Label('Type'),
        Wrap(spacing: 9, runSpacing: 9, children: [
          for (final t in subs) Chip2(t, sub == t, () => setState(() => sub = sub == t ? '' : t)),
        ]),
      ],
      const Label('Note (optional)'),
      TextField(controller: noteC, maxLength: 60, decoration: inputDeco(p, 'e.g. Lunch with friends').copyWith(counterText: '')),
      const Label('Date'),
      Align(
        alignment: Alignment.centerLeft,
        child: Chip2('📅 ${ymd(date)}', false, () async {
          final d = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100));
          if (d != null) setState(() => date = d);
        }),
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 9, runSpacing: 9, children: [
        Chip2('★ Save as quick add', false, () {
          final a = _amt;
          if (a == null || a <= 0) { setState(() => err = 'Enter an amount first.'); return; }
          s.addQuick(Quick(a, cat, sub, noteC.text.trim()));
          setState(() => err = '');
        }),
        if (widget.edit != null)
          Chip2('Delete entry', false, () async {
            if (await confirm(context, 'Delete this entry?')) {
              s.deleteEntry(widget.edit!.id);
              if (context.mounted) Navigator.pop(context);
            }
          }),
      ]),
      SizedBox(height: 22, child: Text(err, style: const TextStyle(color: Color(0xFFD6453D), fontSize: 13))),
      Row(children: [
        Expanded(flex: 10, child: BigBtn('Cancel', () => Navigator.pop(context))),
        const SizedBox(width: 12),
        Expanded(flex: 14, child: BigBtn('Save entry ›', _save, go: true)),
      ]),
    ]);
  }
}

class _CatSheet extends StatefulWidget {
  final AppStore s;
  const _CatSheet(this.s);
  @override
  State<_CatSheet> createState() => _CatSheetState();
}

class _CatSheetState extends State<_CatSheet> {
  final nameC = TextEditingController();
  String emoji = AppStore.emojis.first;
  String err = '';
  AppStore get s => widget.s;

  @override
  void dispose() {
    nameC.dispose();
    super.dispose();
  }

  void _add() {
    final e = s.addCat(nameC.text, emoji);
    if (e != null) { setState(() => err = e); return; }
    Navigator.pop(context, s.custom.last.id);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return _sheetShell(context, p, [
      _sheetHeader(context, p, 'New category.'),
      const Label('Name'),
      TextField(controller: nameC, maxLength: 20, decoration: inputDeco(p, 'e.g. Movies').copyWith(counterText: '')),
      const Label('Icon'),
      Wrap(spacing: 9, runSpacing: 9, children: [
        for (final e in AppStore.emojis) Chip2(e, emoji == e, () => setState(() => emoji = e)),
      ]),
      const Label('Your categories (tap to delete)'),
      Wrap(spacing: 9, runSpacing: 9, children: [
        if (s.custom.isEmpty) Text('None yet', style: mono(p.mute)),
        for (final c in s.custom)
          Chip2('${c.icon} ${c.name} ×', false, () {
            setState(() => err = s.deleteCat(c.id) ? '' : 'This category has entries. Delete them first.');
          }),
      ]),
      SizedBox(height: 26, child: Padding(padding: const EdgeInsets.only(top: 8), child: Text(err, style: const TextStyle(color: Color(0xFFD6453D), fontSize: 13)))),
      Row(children: [
        Expanded(flex: 10, child: BigBtn('Close', () => Navigator.pop(context))),
        const SizedBox(width: 12),
        Expanded(flex: 14, child: BigBtn('Add category ›', _add, go: true)),
      ]),
    ]);
  }
}
