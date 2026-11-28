import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'util.dart';

Widget _page(BuildContext context, String title, List<Widget> children) {
  final p = Pal.of(context);
  return Scaffold(
    appBar: AppBar(
      title: Text(title, style: heavy(p.ink, 24)),
      leading: Padding(padding: const EdgeInsets.all(6), child: SqBtn('‹', () => Navigator.pop(context))),
      leadingWidth: 56,
    ),
    body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: children)),
  );
}

void _open(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

class SettingsPage extends StatelessWidget {
  final AppStore s;
  const SettingsPage(this.s, {super.key});

  Widget _row(BuildContext c, String icon, String title, String sub, Widget page) {
    final p = Pal.of(c);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Brut(
        onTap: () => _open(c, page),
        child: Row(children: [
          Container(
            width: 40, height: 40, alignment: Alignment.center,
            decoration: BoxDecoration(color: p.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.ink, width: 2.5)),
            child: Text(icon, style: const TextStyle(fontSize: 20)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: p.ink)),
              Text(sub, style: TextStyle(fontSize: 13, color: p.mute)),
            ]),
          ),
          Text('›', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: p.ink)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _page(context, 'Settings.', [
        const SizedBox(height: 8),
        _row(context, '🎨', 'Appearance', 'System, light or dark', AppearancePage(s)),
        _row(context, '🎯', 'Budgets', 'Monthly limit per category', BudgetsPage(s)),
        _row(context, '🔁', 'Recurring bills', 'Rent, recharge, electricity', RecurringPage(s)),
        _row(context, '💾', 'Backup and restore', 'Export or import your data', BackupPage(s)),
        _row(context, '🔒', 'App lock', 'PIN to open Stackd', LockPage(s)),
      ]);
}

class AppearancePage extends StatelessWidget {
  final AppStore s;
  const AppearancePage(this.s, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (context, _) => _page(context, 'Appearance.', [
          const Label('Theme'),
          Wrap(spacing: 9, runSpacing: 9, children: [
            Chip2('System', s.theme == 'system', () => s.setTheme('system')),
            Chip2('Light', s.theme == 'light', () => s.setTheme('light')),
            Chip2('Dark', s.theme == 'dark', () => s.setTheme('dark')),
          ]),
        ]),
      );
}

class BudgetsPage extends StatefulWidget {
  final AppStore s;
  const BudgetsPage(this.s, {super.key});
  @override
  State<BudgetsPage> createState() => _BudgetsPageState();
}

class _BudgetsPageState extends State<BudgetsPage> {
  final _c = <String, TextEditingController>{};
  @override
  void dispose() {
    for (final c in _c.values) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final s = widget.s;
    return _page(context, 'Budgets.', [
      const Label('Monthly limit in ₹ (blank = no limit)'),
      for (final c in s.cats)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            Expanded(child: Text('${c.icon} ${c.name}', style: TextStyle(fontWeight: FontWeight.w600, color: p.ink))),
            SizedBox(
              width: 140,
              child: TextField(
                controller: _c.putIfAbsent(c.id, () {
                  final b = s.budgets[c.id];
                  return TextEditingController(text: b == null ? '' : b.toStringAsFixed(b == b.roundToDouble() ? 0 : 2));
                }),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: inputDeco(p, 'No limit'),
                onChanged: (v) => s.setBudget(c.id, double.tryParse(v.trim())),
              ),
            ),
          ]),
        ),
    ]);
  }
}

class RecurringPage extends StatefulWidget {
  final AppStore s;
  const RecurringPage(this.s, {super.key});
  @override
  State<RecurringPage> createState() => _RecurringPageState();
}

class _RecurringPageState extends State<RecurringPage> {
  final amtC = TextEditingController(), nameC = TextEditingController(), dayC = TextEditingController();
  String cat = 'bills', msg = '';
  @override
  void dispose() {
    amtC.dispose(); nameC.dispose(); dayC.dispose();
    super.dispose();
  }

  void _add() {
    final a = double.tryParse(amtC.text.trim());
    final d = int.tryParse(dayC.text.trim());
    final n = nameC.text.trim();
    if (a == null || a <= 0 || n.isEmpty || d == null || d < 1 || d > 28) {
      setState(() => msg = 'Add an amount, a name and a day from 1 to 28.');
      return;
    }
    final t = DateTime.now();
    final past = d < t.day; // already passed this month: start next month
    widget.s.addRule(Rule(a, cat, n, d, past ? ym(t) : ''));
    widget.s.genRec();
    amtC.clear(); nameC.clear(); dayC.clear();
    setState(() => msg = 'Added. It posts on day $d of each month, starting ${past ? 'next month' : 'this month'}.');
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final s = widget.s;
    return _page(context, 'Recurring bills.', [
      const Label('Your recurring bills (tap to remove)'),
      Wrap(spacing: 9, runSpacing: 9, children: [
        if (s.rules.isEmpty) Text('None yet', style: mono(p.mute)),
        for (var i = 0; i < s.rules.length; i++)
          Chip2('${s.rules[i].name} ${inr(s.rules[i].amt)} · day ${s.rules[i].day} ×', false, () {
            s.removeRule(i);
            setState(() {});
          }),
      ]),
      const Label('Add a bill'),
      Row(children: [
        Expanded(child: TextField(controller: amtC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: inputDeco(p, 'Amount'))),
        const SizedBox(width: 8),
        Brut(
          radius: 14, shadow: 3, pad: const EdgeInsets.symmetric(horizontal: 10),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: s.cats.any((c) => c.id == cat) ? cat : 'bills', dropdownColor: p.card,
              style: TextStyle(color: p.ink, fontWeight: FontWeight.w600),
              items: [for (final c in s.cats) DropdownMenuItem(value: c.id, child: Text(c.name))],
              onChanged: (v) => setState(() => cat = v ?? 'bills'),
            ),
          ),
        ),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: TextField(controller: nameC, maxLength: 30, decoration: inputDeco(p, 'Name, e.g. Room rent').copyWith(counterText: ''))),
        const SizedBox(width: 8),
        SizedBox(width: 110, child: TextField(controller: dayC, keyboardType: TextInputType.number, decoration: inputDeco(p, 'Day 1-28'))),
      ]),
      const SizedBox(height: 12),
      Align(alignment: Alignment.centerLeft, child: Chip2('＋ Add recurring bill', false, _add)),
      Padding(padding: const EdgeInsets.only(top: 12), child: Text(msg, style: TextStyle(color: p.mute, fontSize: 13))),
    ]);
  }
}

class BackupPage extends StatefulWidget {
  final AppStore s;
  const BackupPage(this.s, {super.key});
  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  final c = TextEditingController();
  String msg = '';
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return _page(context, 'Backup.', [
      const Label('Backup'),
      TextField(controller: c, maxLines: 6, decoration: inputDeco(p, 'Export fills this box. Paste a backup here to import.')),
      const SizedBox(height: 12),
      Wrap(spacing: 9, runSpacing: 9, children: [
        Chip2('Export', false, () {
          c.text = widget.s.exportJson();
          Clipboard.setData(ClipboardData(text: c.text));
          setState(() => msg = 'Copied. Paste it into a note or message and keep it safe.');
        }),
        Chip2('Import', false, () async {
          final ok = await confirm(context, 'Replace everything with this backup?', ok: 'Replace');
          if (!ok) return;
          setState(() => msg = widget.s.importJson(c.text) ? 'Backup restored.' : 'That backup could not be read.');
        }),
      ]),
      Padding(padding: const EdgeInsets.only(top: 12), child: Text(msg, style: TextStyle(color: p.mute, fontSize: 13))),
    ]);
  }
}

class LockPage extends StatefulWidget {
  final AppStore s;
  const LockPage(this.s, {super.key});
  @override
  State<LockPage> createState() => _LockPageState();
}

class _LockPageState extends State<LockPage> {
  final c = TextEditingController();
  String msg = '';
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return _page(context, 'App lock.', [
      Label('4-digit PIN (a convenience lock kept on this device)${widget.s.pin != null ? ' · currently ON' : ''}'),
      TextField(controller: c, obscureText: true, maxLength: 4, keyboardType: TextInputType.number, decoration: inputDeco(p, 'PIN').copyWith(counterText: '')),
      const SizedBox(height: 12),
      Wrap(spacing: 9, runSpacing: 9, children: [
        Chip2('Set', false, () {
          if (!RegExp(r'^\d{4}$').hasMatch(c.text)) { setState(() => msg = 'PIN must be 4 digits.'); return; }
          widget.s.setPin(c.text);
          c.clear();
          setState(() => msg = 'PIN set.');
        }),
        Chip2('Remove', false, () {
          widget.s.setPin(null);
          setState(() => msg = 'PIN removed.');
        }),
      ]),
      Padding(padding: const EdgeInsets.only(top: 12), child: Text(msg, style: TextStyle(color: p.mute, fontSize: 13))),
    ]);
  }
}
