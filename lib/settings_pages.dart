import 'dart:io';
import 'package:flutter/material.dart';
import 'category_pages.dart';
import 'goals_page.dart';
import 'models.dart';
import 'services.dart';
import 'store.dart';
import 'theme.dart';
import 'util.dart';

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
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: p.ink)),
            Text(sub, style: TextStyle(fontSize: 13, color: p.mute)),
          ])),
          Text('›', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: p.ink)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => subPage(context, 'Settings.', [
        const SizedBox(height: 8),
        _row(context, '🏷️', 'Categories', 'Add, edit, reorder, hide, delete', CategoriesPage(s)),
        _row(context, '🎯', 'Goals', 'Save up for something', GoalsPage(s)),
        _row(context, '🏦', 'Accounts', 'Cash, UPI, Bank and your own', AccountsPage(s)),
        _row(context, '💱', 'Currency', 'Symbol and number format', CurrencyPage(s)),
        _row(context, '🎯', 'Budgets', 'Monthly limit per category', BudgetsPage(s)),
        _row(context, '🔁', 'Recurring bills', 'Rent, recharge, electricity', RecurringPage(s)),
        _row(context, '💾', 'Backup and export', 'Backups, CSV, PDF report, restore', BackupPage(s)),
        _row(context, '🎨', 'Appearance', 'System, light or dark', AppearancePage(s)),
        _row(context, '🔒', 'App lock', 'PIN and fingerprint', LockPage(s)),
      ]);
}

class AppearancePage extends StatelessWidget {
  final AppStore s;
  const AppearancePage(this.s, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (context, _) => subPage(context, 'Appearance.', [
          const Label('Theme'),
          Wrap(spacing: 9, runSpacing: 9, children: [
            Chip2('System', s.theme == 'system', () => s.setTheme('system')),
            Chip2('Light', s.theme == 'light', () => s.setTheme('light')),
            Chip2('Dark', s.theme == 'dark', () => s.setTheme('dark')),
          ]),
        ]),
      );
}

class CurrencyPage extends StatelessWidget {
  final AppStore s;
  const CurrencyPage(this.s, {super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final p = Pal.of(context);
          return subPage(context, 'Currency.', [
            const Label('Symbol'),
            Wrap(spacing: 9, runSpacing: 9, children: [
              for (final c in const ['₹', r'$', '€', '£', '¥', '₩']) Chip2(c, s.currency == c, () => s.setCurrency(c)),
            ]),
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text('Preview: ${money(1234567.5)}\n₹ uses 12,34,567 grouping. Other currencies use 1,234,567. Existing amounts are not converted, only displayed with the new symbol.',
                  style: TextStyle(color: p.mute)),
            ),
          ]);
        },
      );
}

class AccountsPage extends StatefulWidget {
  final AppStore s;
  const AccountsPage(this.s, {super.key});
  @override
  State<AccountsPage> createState() => _AccountsState();
}

class _AccountsState extends State<AccountsPage> {
  final nameC = TextEditingController(), iconC = TextEditingController(text: '💳');
  String msg = '';
  AppStore get s => widget.s;
  @override
  void dispose() { nameC.dispose(); iconC.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return subPage(context, 'Accounts.', [
      const Label('Net by account (money in minus money out)'),
      for (final a in s.accounts)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Brut(
            child: Row(children: [
              Text('${a.icon} ${a.name}', style: TextStyle(fontWeight: FontWeight.w700, color: p.ink)),
              const Spacer(),
              Text(money(s.accountNet(a.id)), style: heavy(s.accountNet(a.id) < 0 ? p.red : p.green, 16)),
            ]),
          ),
        ),
      Text('Transfers move money between accounts without counting as spending. Use "Transfer" when adding an entry.', style: TextStyle(color: p.mute, fontSize: 12)),
      const Label('Your accounts (tap to remove)'),
      Wrap(spacing: 9, runSpacing: 9, children: [
        for (final a in s.accounts)
          Chip2('${a.icon} ${a.name} ×', false, () => setState(() => msg = s.deleteAccount(a.id) ? '' : 'An account with entries (or your last account) cannot be removed.')),
      ]),
      const Label('Add an account'),
      Row(children: [
        SizedBox(width: 70, child: TextField(controller: iconC, decoration: inputDeco(p, '💳'), style: const TextStyle(fontSize: 20))),
        const SizedBox(width: 8),
        Expanded(child: TextField(controller: nameC, maxLength: 20, decoration: inputDeco(p, 'e.g. Credit card').copyWith(counterText: ''))),
      ]),
      const SizedBox(height: 12),
      Align(alignment: Alignment.centerLeft, child: Chip2('＋ Add account', false, () {
        final n = nameC.text.trim();
        if (n.isEmpty) { setState(() => msg = 'Enter a name.'); return; }
        s.addAccount(n, iconC.text.trim().isEmpty ? '💳' : iconC.text.trim());
        nameC.clear();
        setState(() => msg = '');
      })),
      Padding(padding: const EdgeInsets.only(top: 12), child: Text(msg, style: TextStyle(color: p.mute, fontSize: 13))),
    ]);
  }
}

class BudgetsPage extends StatefulWidget {
  final AppStore s;
  const BudgetsPage(this.s, {super.key});
  @override
  State<BudgetsPage> createState() => _BudgetsState();
}

class _BudgetsState extends State<BudgetsPage> {
  final _c = <String, TextEditingController>{};
  @override
  void dispose() { for (final c in _c.values) { c.dispose(); } super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final s = widget.s;
    final list = s.cats.where((c) => c.type == 'expense').toList();
    return subPage(context, 'Budgets.', [
      Label('Monthly limit in ${Fmt.symbol} (blank = no limit)'),
      if (list.isEmpty) Text('No spend categories yet.', style: TextStyle(color: p.mute)),
      for (final c in list)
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
  State<RecurringPage> createState() => _RecurringState();
}

class _RecurringState extends State<RecurringPage> {
  final amtC = TextEditingController(), nameC = TextEditingController(), dayC = TextEditingController();
  String? cat;
  String msg = '';
  @override
  void dispose() { amtC.dispose(); nameC.dispose(); dayC.dispose(); super.dispose(); }

  void _add() {
    final a = double.tryParse(amtC.text.trim());
    final d = int.tryParse(dayC.text.trim());
    final n = nameC.text.trim();
    final c = cat ?? (widget.s.visibleCats.isEmpty ? null : widget.s.visibleCats.first.id);
    if (c == null || a == null || a <= 0 || n.isEmpty || d == null || d < 1 || d > 28) {
      setState(() => msg = 'Add an amount, a name, a category and a day from 1 to 28.');
      return;
    }
    final t = DateTime.now();
    final past = d < t.day;
    widget.s.addRule(Rule(a, c, n, d, past ? ym(t) : ''));
    widget.s.genRec();
    amtC.clear(); nameC.clear(); dayC.clear();
    setState(() => msg = 'Added. It posts on day $d of each month, starting ${past ? 'next month' : 'this month'}.');
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final s = widget.s;
    final vc = s.visibleCats;
    final sel = vc.any((c) => c.id == cat) ? cat : (vc.isEmpty ? null : vc.first.id);
    return subPage(context, 'Recurring bills.', [
      const Label('Your recurring bills (tap to remove)'),
      Wrap(spacing: 9, runSpacing: 9, children: [
        if (s.rules.isEmpty) Text('None yet', style: mono(p.mute)),
        for (var i = 0; i < s.rules.length; i++)
          Chip2('${s.rules[i].name} ${money(s.rules[i].amt)} · day ${s.rules[i].day} ×', false, () { s.removeRule(i); setState(() {}); }),
      ]),
      const Label('Add a bill'),
      Row(children: [
        Expanded(child: TextField(controller: amtC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: inputDeco(p, 'Amount'))),
        const SizedBox(width: 8),
        Brut(
          radius: 14, shadow: 3, pad: const EdgeInsets.symmetric(horizontal: 10),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: sel, dropdownColor: p.card, style: TextStyle(color: p.ink, fontWeight: FontWeight.w600),
              items: [for (final c in vc) DropdownMenuItem(value: c.id, child: Text('${c.icon} ${c.name}'))],
              onChanged: (v) => setState(() => cat = v),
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
  State<BackupPage> createState() => _BackupState();
}

class _BackupState extends State<BackupPage> {
  final c = TextEditingController();
  String msg = '';
  @override
  void dispose() { c.dispose(); super.dispose(); }

  Future<void> _run(String label, Future<void> Function() f) async {
    try {
      await f();
      if (mounted) setState(() => msg = '');
    } catch (e) {
      if (mounted) setState(() => msg = '$label failed. Try again.');
    }
  }

  Future<void> _restore(File f) async {
    if (!await confirm(context, 'Replace current data with ${f.uri.pathSegments.last}? A safety copy is kept.', ok: 'Restore')) return;
    final ok = widget.s.importJson(await f.readAsString());
    if (mounted) setState(() => msg = ok ? 'Backup restored.' : 'That backup could not be read.');
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final s = widget.s;
    return subPage(context, 'Backup and export.', [
      const Label('Share or save a file'),
      Wrap(spacing: 9, runSpacing: 9, children: [
        Chip2('Backup file (.json)', false, () => _run('Backup', () => Backup.shareBackup(s))),
        Chip2('Entries (.csv)', false, () => _run('CSV export', () => Backup.shareCsv(s))),
        Chip2('${monthLabel(s.view)} report (.pdf)', false, () => _run('PDF export', () => Backup.sharePdf(s))),
      ]),
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text('Choose Drive, WhatsApp, Email or Files in the share sheet. CSV opens in Excel and Google Sheets.', style: TextStyle(color: p.mute, fontSize: 12)),
      ),
      const Label('Automatic daily backups (last 7 kept on this phone)'),
      FutureBuilder<List<File>>(
        future: Backup.list(),
        builder: (context, snap) {
          final files = snap.data ?? [];
          if (files.isEmpty) return Text('None yet. One is saved automatically each day you open the app.', style: TextStyle(color: p.mute));
          return Wrap(spacing: 9, runSpacing: 9, children: [
            for (final f in files) Chip2('↺ ${f.uri.pathSegments.last.replaceAll('stackd_', '').replaceAll('.json', '')}', false, () => _restore(f)),
          ]);
        },
      ),
      const Label('Restore from pasted text'),
      TextField(controller: c, maxLines: 5, decoration: inputDeco(p, 'Paste a backup here. Works with backups from older versions and the web version.')),
      const SizedBox(height: 12),
      Align(alignment: Alignment.centerLeft, child: Chip2('Import', false, () async {
        if (!await confirm(context, 'Replace current data with this backup? A safety copy is kept.', ok: 'Replace')) return;
        setState(() => msg = s.importJson(c.text) ? 'Backup restored.' : 'That backup could not be read.');
      })),
      Padding(padding: const EdgeInsets.only(top: 12), child: Text(msg, style: TextStyle(color: p.mute, fontSize: 13))),
    ]);
  }
}

class LockPage extends StatefulWidget {
  final AppStore s;
  const LockPage(this.s, {super.key});
  @override
  State<LockPage> createState() => _LockState();
}

class _LockState extends State<LockPage> {
  final c = TextEditingController();
  String msg = '';
  AppStore get s => widget.s;
  @override
  void dispose() { c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return subPage(context, 'App lock.', [
      Label('4-digit PIN${s.pinHash != null ? ' · currently ON' : ''}'),
      TextField(controller: c, obscureText: true, maxLength: 4, keyboardType: TextInputType.number, decoration: inputDeco(p, 'PIN').copyWith(counterText: '')),
      const SizedBox(height: 12),
      Wrap(spacing: 9, runSpacing: 9, children: [
        Chip2('Set PIN', false, () {
          if (!RegExp(r'^\d{4}$').hasMatch(c.text)) { setState(() => msg = 'PIN must be 4 digits.'); return; }
          s.setPin(c.text);
          c.clear();
          setState(() => msg = 'PIN set.');
        }),
        if (s.pinHash != null) Chip2('Remove PIN', false, () { s.setPin(null); setState(() => msg = 'PIN removed.'); }),
        if (s.pinHash != null)
          Chip2(s.biometric ? '☝ Fingerprint: ON' : '☝ Fingerprint: OFF', s.biometric, () async {
            if (s.biometric) { s.setBiometric(false); setState(() {}); return; }
            if (await Bio.available() && await Bio.auth()) {
              s.setBiometric(true);
              if (mounted) setState(() => msg = 'Fingerprint unlock on.');
            } else if (mounted) {
              setState(() => msg = 'Fingerprint is not available. Check the phone has one enrolled and the Android setup in the README is done.');
            }
          }),
      ]),
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text('${msg.isEmpty ? '' : '$msg\n\n'}The PIN is stored as a salted hash on this device. It keeps casual snoopers out but is not strong security.', style: TextStyle(color: p.mute, fontSize: 13)),
      ),
    ]);
  }
}
