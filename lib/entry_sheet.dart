import 'package:flutter/material.dart';
import 'category_pages.dart';
import 'fx.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'util.dart';
import 'widgets.dart';

Future<void> showEntrySheet(BuildContext context, AppStore s, {Entry? edit, String? type}) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EntrySheet(s, edit, type),
    );

class _EntrySheet extends StatefulWidget {
  final AppStore s;
  final Entry? edit;
  final String? type;
  const _EntrySheet(this.s, this.edit, this.type);
  @override
  State<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<_EntrySheet> {
  final noteC = TextEditingController();
  String amt = '', cat = '', sub = '', acc = 'cash', err = '', mode = 'expense', to = '';
  late DateTime date;
  AppStore get s => widget.s;

  @override
  void initState() {
    super.initState();
    final e = widget.edit;
    if (e != null) {
      amt = e.amt == e.amt.roundToDouble() ? e.amt.toStringAsFixed(0) : e.amt.toString();
      cat = e.cat; mode = s.cat(e.cat).type; sub = e.sub; acc = e.acc; noteC.text = e.note; if (e.to.isNotEmpty) to = e.to;
      date = DateTime.parse(e.date);
    } else {
      mode = widget.type ?? 'expense';
      final vc = s.visibleCats.where((c) => c.type == mode).toList();
      cat = vc.isEmpty ? '' : vc.first.id;
      acc = s.accounts.first.id;
      to = s.accounts.length > 1 ? s.accounts[1].id : s.accounts.first.id;
      date = ym(s.view) == ym(DateTime.now()) ? DateTime.now() : s.view;
    }
  }

  @override
  void dispose() {
    noteC.dispose();
    super.dispose();
  }

  void _key(String k) => setState(() {
        err = '';
        if (k == '⌫') {
          if (amt.isNotEmpty) amt = amt.substring(0, amt.length - 1);
        } else if (k == '.') {
          if (!amt.contains('.')) amt = amt.isEmpty ? '0.' : '$amt.';
        } else {
          if (amt.contains('.') && amt.split('.')[1].length >= 2) return;
          if (amt.length >= 10) return;
          amt = amt == '0' ? k : '$amt$k';
        }
      });

  double? get _amt => double.tryParse(amt);

  void _setMode(String t) => setState(() {
        mode = t;
        final l = s.visibleCats.where((c) => c.type == t).toList();
        cat = t == 'transfer' ? transferId : (l.isEmpty ? '' : l.first.id);
        sub = '';
        err = '';
      });

  void _save() {
    final a = _amt;
    final xfer = mode == 'transfer';
    if (!xfer && cat.isEmpty) { setState(() => err = 'Pick a category, or tap ＋ New to create one.'); Fx.warn(); return; }
    if (a == null || a <= 0) { setState(() => err = 'Enter an amount greater than 0.'); Fx.warn(); return; }
    if (xfer && acc == to) { setState(() => err = 'Pick two different accounts.'); Fx.warn(); return; }
    final month = ymd(date).substring(0, 7);
    final before = xfer ? 0.0 : s.budgetPct(cat, month);
    final e = Entry(id: widget.edit?.id ?? s.newId(), amt: a, cat: xfer ? transferId : cat, sub: xfer ? '' : sub,
        note: noteC.text.trim(), date: ymd(date), acc: acc, to: xfer ? to : '');
    final m = ScaffoldMessenger.of(context);
    final overlay = Overlay.of(context, rootOverlay: true);
    widget.edit == null ? s.addEntry(e) : s.updateEntry(e);
    Navigator.pop(context);
    final after = xfer ? 0.0 : s.budgetPct(cat, month);
    final c = s.cat(cat);
    String msg;
    if (before < 1 && after >= 1) {
      msg = '${c.icon} ${c.name} is over budget 😬';
      Fx.warn();
    } else if (before < .8 && after >= .8) {
      msg = '${c.icon} ${c.name} is at ${(after * 100).round()}% of its budget 👀';
      Fx.heavy();
    } else if (mode == 'income' && widget.edit == null) {
      msg = 'Money in 💸';
      Fx.win();
      Fx.confetti(overlay, ['💸', '💰', '✨', '🤑']);
    } else {
      msg = widget.edit == null ? (xfer ? 'Moved 🔁' : 'Locked in ✅') : 'Updated ✅';
      Fx.medium();
    }
    m.clearSnackBars();
    m.showSnackBar(SnackBar(content: Text(msg)));
  }

  void _fill(Entry? e) {
    if (e == null) return;
    setState(() {
      amt = e.amt == e.amt.roundToDouble() ? e.amt.toStringAsFixed(0) : e.amt.toString();
      cat = e.cat; mode = s.cat(e.cat).type; sub = e.sub; acc = e.acc; noteC.text = e.note; if (e.to.isNotEmpty) to = e.to;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final c = s.cat(cat);
    final subs = cat.isEmpty ? <String>[] : c.subs;
    final vc = s.visibleCats;
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        border: Border.all(color: p.ink, width: 2.5),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            SqBtn('‹', () => Navigator.pop(context)),
            const SizedBox(width: 12),
            Text(widget.edit == null ? (mode == 'income' ? 'Add income.' : mode == 'transfer' ? 'Move money.' : 'Add entry.') : 'Edit entry.', style: heavy(p.ink, 24)),
          ]),
          const SizedBox(height: 14),
          // amount display
          Brut(
            color: p.bg, radius: 16, shadow: 3,
            child: Row(children: [
              Text(Fmt.symbol, style: heavy(p.mute, 28)),
              const SizedBox(width: 8),
              Expanded(child: FittedBox(alignment: Alignment.centerLeft, fit: BoxFit.scaleDown, child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 140),
                transitionBuilder: (c, a) => ScaleTransition(scale: Tween(begin: .8, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)), child: c),
                child: Text(amt.isEmpty ? '0' : amt, key: ValueKey(amt), style: heavy(amt.isEmpty ? p.mute : p.ink, 38)),
              ))),
            ]),
          ),
          if (widget.edit == null && (s.lastEntry != null || s.quick.isNotEmpty)) ...[
            const SizedBox(height: 12),
            Wrap(spacing: 9, runSpacing: 9, children: [
              if (s.lastEntry != null) Chip2('↻ Repeat last', false, () => _fill(s.lastEntry)),
              for (final q in s.quick)
                Chip2('${s.cat(q.cat).icon} ${q.note.isEmpty ? s.cat(q.cat).name : q.note} ${money(q.amt)}', false, () {
                  setState(() {
                    cat = q.cat; mode = s.cat(q.cat).type; sub = q.sub;
                    amt = q.amt == q.amt.roundToDouble() ? q.amt.toStringAsFixed(0) : q.amt.toString();
                    noteC.text = q.note;
                  });
                }),
            ]),
          ],
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 2.6,
            children: [
              for (final k in ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0', '⌫'])
                Brut(radius: 12, shadow: 2, pad: EdgeInsets.zero, onTap: () => _key(k),
                    child: Center(child: Text(k, style: heavy(p.ink, 20)))),
            ],
          ),
          const Label('Add as'),
          Wrap(spacing: 9, runSpacing: 9, children: [
            for (final t in [...catTypes, 'transfer']) Chip2(t == 'transfer' ? 'Transfer' : typeNames[t]!, mode == t, () => _setMode(t)),
          ]),
          if (mode == 'transfer') ...[
            const Label('From'),
            Wrap(spacing: 9, runSpacing: 9, children: [
              for (final a in s.accounts) Chip2('${a.icon} ${a.name}', acc == a.id, () => setState(() => acc = a.id)),
            ]),
            const Label('To'),
            Wrap(spacing: 9, runSpacing: 9, children: [
              for (final a in s.accounts) Chip2('${a.icon} ${a.name}', to == a.id, () => setState(() => to = a.id)),
            ]),
          ] else ...[
          const Label('Category'),
          Wrap(spacing: 9, runSpacing: 9, children: [
            for (final x in vc.where((x) => x.type == mode))
              Chip2('${x.icon} ${x.name}', cat == x.id, () => setState(() { cat = x.id; sub = ''; })),
            Chip2('＋ New', false, () async {
              final id = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => CategoryEditorPage(s, initialType: mode)));
              if (!mounted) return;
              setState(() { if (id != null) { cat = id; mode = s.cat(id).type; sub = ''; } });
            }),
          ]),
          ],
          if (mode != 'transfer' && subs.isNotEmpty) ...[
            const Label('Type'),
            Wrap(spacing: 9, runSpacing: 9, children: [
              for (final t in subs) Chip2(t, sub == t, () => setState(() => sub = sub == t ? '' : t)),
            ]),
          ],
          if (mode != 'transfer') ...[
            const Label('Account'),
            Wrap(spacing: 9, runSpacing: 9, children: [
              for (final a in s.accounts) Chip2('${a.icon} ${a.name}', acc == a.id, () => setState(() => acc = a.id)),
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
              if (a == null || a <= 0 || cat.isEmpty) { setState(() => err = 'Enter an amount first.'); return; }
              s.addQuick(Quick(a, cat, sub, noteC.text.trim()));
              setState(() => err = '');
            }),
            if (widget.edit != null)
              Chip2('Delete entry', false, () {
                final m = ScaffoldMessenger.of(context);
                final r = s.deleteEntry(widget.edit!.id);
                Navigator.pop(context);
                showUndo(m, s, r);
              }),
          ]),
          SizedBox(height: 24, child: Text(err, style: const TextStyle(color: Color(0xFFD6453D), fontSize: 13))),
          Row(children: [
            Expanded(flex: 10, child: BigBtn('Cancel', () => Navigator.pop(context))),
            const SizedBox(width: 12),
            Expanded(flex: 14, child: BigBtn('Save entry ›', _save, go: true)),
          ]),
        ]),
      ),
    );
  }
}
