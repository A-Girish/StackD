import 'package:flutter/material.dart';
import 'fx.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'util.dart';
import 'widgets.dart';

const _goalEmojis = ['🎯', '📱', '🏍️', '✈️', '💻', '🎧', '🏠', '🎓', '💍', '🎮', '👟', '🚗'];

class GoalsPage extends StatelessWidget {
  final AppStore s;
  const GoalsPage(this.s, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final p = Pal.of(context);
          return subPage(context, 'Goals.', [
            Text('Goals track their own progress. Adding money here does not create an entry, so nothing gets counted twice.', style: TextStyle(color: p.mute)),
            const SizedBox(height: 12),
            Align(alignment: Alignment.centerLeft, child: Chip2('＋ New goal', false, () => showGoalSheet(context, s))),
            const SizedBox(height: 14),
            if (s.goals.isEmpty) const EmptyCard('🎯', 'No goals yet', 'Pick something to save for. Phone, trip, bike, whatever.'),
            for (final g in s.goals) PopIn(child: Padding(padding: const EdgeInsets.only(bottom: 14), child: _GoalCard(s, g))),
          ]);
        },
      );
}

class _GoalCard extends StatelessWidget {
  final AppStore s;
  final Goal g;
  const _GoalCard(this.s, this.g);

  String get _hint {
    final left = g.target - g.saved;
    if (g.done) return '🎉 Smashed it';
    if (g.due.isEmpty) return '${money(left)} to go';
    final d = DateTime.parse(g.due), n = DateTime.now();
    if (d.isBefore(DateTime(n.year, n.month, n.day))) return 'Past the date. ${money(left)} to go';
    final months = (d.year - n.year) * 12 + d.month - n.month;
    final m = months < 1 ? 1 : months;
    return '${money(left)} to go · about ${money(left / m)}/month until ${monthLabel(d)}';
  }

  Future<void> _addMoney(BuildContext context) async {
    final c = TextEditingController();
    final p = Pal.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add to ${g.name}'),
        content: TextField(controller: c, autofocus: true, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: inputDeco(p, 'Amount')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
        ],
      ),
    );
    final a = double.tryParse(c.text.trim());
    if (ok != true || a == null || a <= 0 || !context.mounted) return;
    final was = g.done;
    g.saved += a;
    s.updateGoal(g);
    final m = ScaffoldMessenger.of(context);
    final o = Overlay.of(context, rootOverlay: true);
    m.clearSnackBars();
    if (!was && g.done) {
      Fx.win();
      Fx.confetti(o, ['🎯', '🎉', '✨', '🔥', '💚']);
      m.showSnackBar(SnackBar(content: Text('Goal smashed: ${g.name} 🎯')));
    } else {
      Fx.medium();
      m.showSnackBar(SnackBar(content: Text('+${money(a)} in the bag 💰')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Brut(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(g.icon, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 10),
          Expanded(child: Text(g.name, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: p.ink))),
          Text('${(g.pct * 100).round()}%', style: mono(p.mute)),
        ]),
        const SizedBox(height: 12),
        AnimBar(g.pct, g.done ? p.green : p.red),
        const SizedBox(height: 8),
        Text('${money(g.saved)} of ${money(g.target)}', style: heavy(p.ink, 18)),
        const SizedBox(height: 2),
        Text(_hint, style: TextStyle(color: p.mute, fontSize: 13)),
        const SizedBox(height: 12),
        Wrap(spacing: 9, runSpacing: 9, children: [
          Chip2('＋ Add money', false, () => _addMoney(context)),
          Chip2('Edit', false, () => showGoalSheet(context, s, edit: g)),
        ]),
      ]),
    );
  }
}

Future<void> showGoalSheet(BuildContext context, AppStore s, {Goal? edit}) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _GoalSheet(s, edit),
    );

class _GoalSheet extends StatefulWidget {
  final AppStore s;
  final Goal? edit;
  const _GoalSheet(this.s, this.edit);
  @override
  State<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends State<_GoalSheet> {
  final nameC = TextEditingController(), targetC = TextEditingController();
  String icon = '🎯', due = '', err = '';
  AppStore get s => widget.s;

  @override
  void initState() {
    super.initState();
    final g = widget.edit;
    if (g != null) {
      nameC.text = g.name;
      targetC.text = g.target == g.target.roundToDouble() ? g.target.toStringAsFixed(0) : g.target.toString();
      icon = g.icon;
      due = g.due;
    }
  }

  @override
  void dispose() {
    nameC.dispose();
    targetC.dispose();
    super.dispose();
  }

  void _save() {
    final n = nameC.text.trim();
    final t = double.tryParse(targetC.text.trim());
    if (n.isEmpty || t == null || t <= 0) { setState(() => err = 'Give it a name and a target amount.'); Fx.warn(); return; }
    final g = widget.edit;
    if (g == null) {
      s.addGoal(Goal(s.newGoalId(), n, icon, t, due: due));
    } else {
      g.name = n; g.target = t; g.icon = icon; g.due = due;
      s.updateGoal(g);
    }
    Fx.win();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      decoration: BoxDecoration(color: p.card, border: Border.all(color: p.ink, width: 2.5), borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [SqBtn('‹', () => Navigator.pop(context)), const SizedBox(width: 12), Text(widget.edit == null ? 'New goal.' : 'Edit goal.', style: heavy(p.ink, 24))]),
          const Label('What are you saving for?'),
          TextField(controller: nameC, maxLength: 30, decoration: inputDeco(p, 'e.g. New phone').copyWith(counterText: '')),
          const Label('Pick a vibe'),
          Wrap(spacing: 9, runSpacing: 9, children: [for (final e in _goalEmojis) Chip2(e, icon == e, () => setState(() => icon = e))]),
          Label('Target (${Fmt.symbol})'),
          TextField(controller: targetC, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: inputDeco(p, '50000')),
          const Label('By when (optional)'),
          Wrap(spacing: 9, runSpacing: 9, children: [
            Chip2(due.isEmpty ? '📅 Pick a date' : '📅 $due', due.isNotEmpty, () async {
              final d = await showDatePicker(context: context, initialDate: DateTime.now().add(const Duration(days: 90)), firstDate: DateTime.now(), lastDate: DateTime(2100));
              if (d != null) setState(() => due = ymd(d));
            }),
            if (due.isNotEmpty) Chip2('No date ×', false, () => setState(() => due = '')),
          ]),
          SizedBox(height: 28, child: Padding(padding: const EdgeInsets.only(top: 8), child: Text(err, style: const TextStyle(color: Color(0xFFD6453D), fontSize: 13)))),
          Row(children: [
            if (widget.edit != null) ...[
              Expanded(flex: 10, child: BigBtn('Delete', () async {
                if (await confirm(context, 'Delete this goal?')) {
                  s.deleteGoal(widget.edit!.id);
                  if (context.mounted) Navigator.pop(context);
                }
              })),
              const SizedBox(width: 12),
            ],
            Expanded(flex: 14, child: BigBtn('Save ›', _save, go: true)),
          ]),
        ]),
      ),
    );
  }
}
