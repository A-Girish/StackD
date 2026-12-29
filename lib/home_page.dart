import 'package:flutter/material.dart';
import 'category_pages.dart';
import 'entry_sheet.dart';
import 'fx.dart';
import 'goals_page.dart';
import 'insights_page.dart';
import 'models.dart';
import 'settings_pages.dart';
import 'transactions_page.dart';
import 'store.dart';
import 'theme.dart';
import 'util.dart';
import 'widgets.dart';

class HomePage extends StatelessWidget {
  final AppStore s;
  final VoidCallback onSeeAll;
  const HomePage(this.s, {super.key, required this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final items = s.monthEntries;
    final inc = s.sumType(items, 'income'), spent = s.sumType(items, 'expense'), inv = s.sumType(items, 'investment');
    final tot = <String, double>{}, cnt = <String, int>{};
    for (final e in items) {
      tot[e.cat] = (tot[e.cat] ?? 0) + e.amt;
      cnt[e.cat] = (cnt[e.cat] ?? 0) + 1;
    }
    final recent = List<Entry>.from(items)
      ..sort((a, b) => b.date.compareTo(a.date) != 0 ? b.date.compareTo(a.date) : b.id.compareTo(a.id));
    final now = DateTime.now();
    final due = s.rules.where((r) {
      final df = r.day - now.day;
      return r.last != ym(now) && df >= 0 && df <= 3;
    });
    final isNow = ym(s.view) == ym(now);
    final range = DateTimeRange(start: DateTime(s.view.year, s.view.month, 1), end: DateTime(s.view.year, s.view.month + 1, 0));
    final homeCats = _homeCats(tot);
    final spendCatCount = s.visibleCats.where((c) => c.type != 'income').length;

    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 110), children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(children: [
            Container(
              width: 34, height: 34, alignment: Alignment.center,
              decoration: BoxDecoration(color: p.red, borderRadius: BorderRadius.circular(9), border: Border.all(color: p.ink, width: 2)),
              child: Text(Fmt.symbol, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(width: 10),
            Text('Stackd', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: p.ink)),
          ]),
          Row(children: [
            SqBtn('‹', s.prevMonth),
            SizedBox(width: 74, child: Center(child: Text(monthLabel(s.view), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: p.ink)))),
            SqBtn('›', s.nextMonth),
            const SizedBox(width: 8),
            SqBtn('⚙', () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsPage(s)))),
          ]),
        ]),
        const SizedBox(height: 18),
        Brut(
          color: p.panel, radius: 26, shadow: 7,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Brut(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(isNow ? 'TOTAL SPENT · THIS MONTH' : 'TOTAL SPENT · ${monthLabel(s.view).toUpperCase()}', style: mono(p.mute, size: 11, w: FontWeight.w600)),
                const SizedBox(height: 8),
                FittedBox(child: CountUp(value: spent, style: heavy(p.ink, 40))),
                const SizedBox(height: 14),
                Row(children: [
                  StatTile(p.green, Colors.white, short(inc), 'Income'),
                  StatTile(p.mint, p.mintInk, short(inv), 'Invested'),
                  StatTile(p.pink, p.pinkInk, inc > 0 ? short(inc - spent - inv) : '–', 'Left'),
                  StatTile(p.grey, p.ink, '${items.length}', 'Entries'),
                ]),
              ]),
            ),
            for (final r in due)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Brut(color: p.pink, child: Text('Due soon: ${r.name} ${money(r.amt)} on day ${r.day}',
                    style: TextStyle(fontWeight: FontWeight.w600, color: p.pinkInk))),
              ),
            ..._alerts(p, tot),
            const SectionDiv('Income'),
            PopIn(delay: 60, child: _incomeCard(context, p, inc, items, range)),
            const SectionDiv('Goals'),
            PopIn(delay: 120, child: _goalsCard(context, p)),
            const SectionDiv('Top categories'),
            if (spendCatCount == 0)
              Brut(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryEditorPage(s))),
                child: Center(child: Text('No categories yet. Tap to create one.', style: TextStyle(color: p.mute))),
              )
            else ...[
              _grid(context, p, tot, cnt, range, homeCats),
              if (spendCatCount > homeCats.length) ...[
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerLeft, child: Chip2('All categories ($spendCatCount) ›', false,
                    () => Navigator.push(context, MaterialPageRoute(builder: (_) => AllCategoriesPage(s, range))))),
              ],
            ],
            SectionDiv('Recent'),
            if (recent.isEmpty)
              const EmptyCard('✨', 'Nothing here yet 👀', 'Tap + to log your first one. Swipe an entry left to yeet it.')
            else ...[
              for (final e in recent.take(5)) EntryTile(s, e, onTap: () => showEntrySheet(context, s, edit: e)),
              Align(alignment: Alignment.centerLeft, child: Chip2('See all entries${recent.length > 5 ? ' (${recent.length})' : ''} ›', false, onSeeAll)),
            ],
          ]),
        ),
      ]),
    );
  }

  List<Widget> _alerts(Pal p, Map<String, double> tot) {
    final out = <Widget>[];
    for (final c in s.visibleCats.where((c) => c.type == 'expense')) {
      final b = s.budgets[c.id];
      if (b == null || b <= 0) continue;
      final pct = (tot[c.id] ?? 0) / b;
      if (pct < .8) continue;
      final over = pct >= 1;
      out.add(Padding(
        padding: const EdgeInsets.only(top: 12),
        child: PopIn(
          child: Brut(
            color: over ? p.red : p.pink,
            child: Text(over ? '😬 ${c.icon} ${c.name} is over budget: ${money(tot[c.id] ?? 0)} of ${money(b)}' : '👀 ${c.icon} ${c.name} is at ${(pct * 100).round()}% of its ${money(b)} budget',
                style: TextStyle(fontWeight: FontWeight.w700, color: over ? Colors.white : p.pinkInk)),
          ),
        ),
      ));
    }
    return out;
  }

  void _goals(BuildContext c) => Navigator.push(c, MaterialPageRoute(builder: (_) => GoalsPage(s)));

  Widget _goalsCard(BuildContext context, Pal p) {
    final open = s.goals.where((g) => !g.done).toList();
    final shown = (open.isEmpty ? s.goals : open).take(2).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (shown.isEmpty)
        Brut(
          onTap: () => _goals(context),
          child: Row(children: [
            const Text('🎯', style: TextStyle(fontSize: 26)),
            const SizedBox(width: 12),
            Expanded(child: Text('No goals yet. Set one and watch the bar fill up.', style: TextStyle(color: p.mute))),
          ]),
        )
      else
        for (final g in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Brut(
              onTap: () => _goals(context),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(g.icon, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(g.name, style: TextStyle(fontWeight: FontWeight.w800, color: p.ink))),
                  Text('${(g.pct * 100).round()}%', style: mono(p.mute)),
                ]),
                const SizedBox(height: 10),
                AnimBar(g.pct, g.done ? p.green : p.red),
                const SizedBox(height: 6),
                Text('${money(g.saved)} of ${money(g.target)}', style: mono(p.mute, size: 11, w: FontWeight.w500, ls: 0)),
              ]),
            ),
          ),
      Align(alignment: Alignment.centerLeft, child: Chip2(s.goals.isEmpty ? '＋ New goal' : 'All goals (${s.goals.length}) ›', false, () => _goals(context))),
    ]);
  }

  /// Pinned categories first, then the biggest spends this month, up to 4 (never income).
  List<Cat> _homeCats(Map<String, double> tot) {
    final l = s.visibleCats.where((c) => c.type != 'income').toList();
    final idx = {for (var i = 0; i < l.length; i++) l[i].id: i};
    final pinned = l.where((c) => c.pinned).toList();
    final rest = l.where((c) => !c.pinned).toList()
      ..sort((a, b) {
        final d = (tot[b.id] ?? 0).compareTo(tot[a.id] ?? 0);
        return d != 0 ? d : idx[a.id]!.compareTo(idx[b.id]!);
      });
    return [...pinned, ...rest].take(pinned.length > 4 ? pinned.length : 4).toList();
  }

  Widget _incomeCard(BuildContext context, Pal p, double inc, List<Entry> items, DateTimeRange range) {
    final ids = s.cats.where((c) => c.type == 'income').map((c) => c.id).toSet();
    final n = items.where((e) => ids.contains(e.cat)).length;
    return Brut(
      onTap: ids.isEmpty
          ? null
          : () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(body: TransactionsPage(s, initialCats: ids, initialRange: range, back: true)))),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('INCOME · ${monthLabel(s.view).toUpperCase()}', style: mono(p.mute, size: 11, w: FontWeight.w600)),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: CountUp(value: inc, style: heavy(p.green, 26))),
            Text('$n entries${ids.isEmpty ? '' : ' · tap to view'}', style: TextStyle(color: p.mute, fontSize: 12)),
          ]),
        ),
        const SizedBox(width: 8),
        Chip2('＋ Add income', false, () => showEntrySheet(context, s, type: 'income')),
      ]),
    );
  }

  Widget _grid(BuildContext context, Pal p, Map<String, double> tot, Map<String, int> cnt, DateTimeRange range, List<Cat> list) {
    return LayoutBuilder(builder: (context, box) {
      final w = (box.maxWidth - 12) / 2;
      return Wrap(spacing: 12, runSpacing: 12, children: [
        for (final c in list)
          SizedBox(
            width: w,
            child: Brut(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryDetailPage(s, c.id, range))),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 40, height: 40, alignment: Alignment.center,
                  decoration: BoxDecoration(color: p.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.ink, width: 2.5)),
                  child: Text(c.icon, style: const TextStyle(fontSize: 20)),
                ),
                const SizedBox(height: 10),
                FittedBox(child: Text(money(tot[c.id] ?? 0), style: heavy(c.type == 'income' ? p.green : p.ink, 18))),
                Text('${c.name} · ${cnt[c.id] ?? 0}', maxLines: 1, overflow: TextOverflow.ellipsis, style: mono(p.ink.withOpacity(.75), size: 11, w: FontWeight.w500, ls: 0)),
                if (c.type == 'expense' && s.budgets[c.id] != null) ...[
                  const SizedBox(height: 8),
                  _meter(p, (tot[c.id] ?? 0) / s.budgets[c.id]!),
                  const SizedBox(height: 4),
                  Text('Limit ${short(s.budgets[c.id]!)}', style: mono(p.ink.withOpacity(.75), size: 11, w: FontWeight.w500, ls: 0)),
                ],
              ]),
            ),
          ),
      ]);
    });
  }

  Widget _meter(Pal p, double pct) => AnimBar(pct, pct >= .9 ? p.red : p.green);
}


/// Every spend/invest category for the month (the Home screen only shows the top few).
class AllCategoriesPage extends StatelessWidget {
  final AppStore s;
  final DateTimeRange range;
  const AllCategoriesPage(this.s, this.range, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final p = Pal.of(context);
          final items = s.entries.where((e) => e.date.startsWith(ym(range.start))).toList();
          final tot = <String, double>{}, cnt = <String, int>{};
          for (final e in items) {
            tot[e.cat] = (tot[e.cat] ?? 0) + e.amt;
            cnt[e.cat] = (cnt[e.cat] ?? 0) + 1;
          }
          final list = s.visibleCats.where((c) => c.type != 'income').toList();
          return subPage(context, 'All categories.', [
            Text(monthLabel(range.start), style: mono(p.mute)),
            const SizedBox(height: 12),
            HomePage(s, onSeeAll: () {})._grid(context, p, tot, cnt, range, list),
            const SizedBox(height: 16),
            Align(alignment: Alignment.centerLeft, child: Chip2('Manage categories ›', false, () => Navigator.push(context, MaterialPageRoute(builder: (_) => CategoriesPage(s))))),
          ]);
        },
      );
}
