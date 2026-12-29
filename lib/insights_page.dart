import 'package:flutter/material.dart';
import 'charts.dart';
import 'entry_sheet.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'transactions_page.dart';
import 'util.dart';
import 'widgets.dart';

// ---------- shared analysis helpers ----------
DateTimeRange presetRange(AppStore s, String pr) {
  final n = DateTime.now();
  switch (pr) {
    case 'last':
      return DateTimeRange(start: DateTime(n.year, n.month - 1, 1), end: DateTime(n.year, n.month, 0));
    case 'year':
      return DateTimeRange(start: DateTime(n.year, 1, 1), end: DateTime(n.year, 12, 31));
    case 'all':
      if (s.entries.isEmpty) break;
      final first = DateTime.parse(s.entries.map((e) => e.date).reduce((a, b) => a.compareTo(b) < 0 ? a : b));
      return DateTimeRange(start: first, end: first.isAfter(n) ? first : n);
  }
  return DateTimeRange(start: DateTime(n.year, n.month, 1), end: DateTime(n.year, n.month + 1, 0));
}

List<Entry> entriesIn(AppStore s, DateTimeRange r) =>
    s.entries.where((e) => e.date.compareTo(ymd(r.start)) >= 0 && e.date.compareTo(ymd(r.end)) <= 0).toList();

DateTimeRange prevRange(DateTimeRange r) {
  final len = r.end.difference(r.start).inDays + 1;
  final end = r.start.subtract(const Duration(days: 1));
  return DateTimeRange(start: end.subtract(Duration(days: len - 1)), end: end);
}

List<double> monthlySeries(AppStore s, DateTime endMonth, int n, bool Function(Entry) test) => [
      for (var i = n - 1; i >= 0; i--)
        s.entries
            .where((e) => e.date.startsWith(ym(DateTime(endMonth.year, endMonth.month - i))) && test(e))
            .fold<double>(0, (a, e) => a + e.amt)
    ];

List<String> monthLabels(DateTime endMonth, int n) =>
    [for (var i = n - 1; i >= 0; i--) monthShort(DateTime(endMonth.year, endMonth.month - i))];

String rangeLabel(DateTimeRange r) => '${ymd(r.start)} → ${ymd(r.end)}';

// ---------- Insights tab ----------
class InsightsPage extends StatefulWidget {
  final AppStore s;
  const InsightsPage(this.s, {super.key});
  @override
  State<InsightsPage> createState() => _InsightsState();
}

class _InsightsState extends State<InsightsPage> {
  String preset = 'month', type = 'expense';
  DateTimeRange? custom;
  int? sel;
  AppStore get s => widget.s;
  DateTimeRange get range => preset == 'custom' && custom != null ? custom! : presetRange(s, preset);

  Widget _card(Pal p, String title, Widget child) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Brut(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title.toUpperCase(), style: mono(p.mute, size: 11, w: FontWeight.w600)),
            const SizedBox(height: 12),
            child,
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final r = range;
    final list = entriesIn(s, r);
    final prev = entriesIn(s, prevRange(r));
    final inc = s.sumType(list, 'income'), spent = s.sumType(list, 'expense'), inv = s.sumType(list, 'investment');
    final prevSpent = s.sumType(prev, 'expense');
    final rate = inc > 0 ? ((inc - spent) / inc * 100) : null;

    // donut data for selected type
    final byCat = <String, double>{};
    for (final e in list) {
      if (s.cat(e.cat).type == type) byCat[e.cat] = (byCat[e.cat] ?? 0) + e.amt;
    }
    final keys = byCat.keys.toList()..sort((a, b) => byCat[b]!.compareTo(byCat[a]!));
    final typeTotal = byCat.values.fold<double>(0, (a, b) => a + b);
    final sIdx = (sel != null && sel! < keys.length) ? sel : null;

    // trend
    final long = preset == 'year' || preset == 'all';
    final n = long ? 12 : 6;
    final endM = DateTime(r.end.year, r.end.month);
    final trend = [
      LineSeries(monthlySeries(s, endM, n, (e) => s.cat(e.cat).type == 'expense'), p.red),
      LineSeries(monthlySeries(s, endM, n, (e) => s.cat(e.cat).type == 'income'), p.green),
      LineSeries(monthlySeries(s, endM, n, (e) => s.cat(e.cat).type == 'investment'), const Color(0xFF8B5CF6)),
    ];

    // weekday pattern + top notes (expenses)
    final wd = List<double>.filled(7, 0);
    final notes = <String, double>{}, noteLabel = <String, String>{}, noteCnt = <String, int>{};
    for (final e in list.where((e) => s.cat(e.cat).type == 'expense')) {
      wd[DateTime.parse(e.date).weekday - 1] += e.amt;
      final label = e.note.trim().isNotEmpty ? e.note.trim() : e.sub.isNotEmpty ? e.sub : s.cat(e.cat).name;
      final k = label.toLowerCase();
      notes[k] = (notes[k] ?? 0) + e.amt;
      noteLabel.putIfAbsent(k, () => label);
      noteCnt[k] = (noteCnt[k] ?? 0) + 1;
    }
    final wdMax = wd.fold<double>(0, (a, b) => b > a ? b : a);
    final topNotes = notes.keys.toList()..sort((a, b) => notes[b]!.compareTo(notes[a]!));

    // investments
    final invAll = s.entries.where((e) => s.cat(e.cat).type == 'investment').toList();
    final invBySub = <String, double>{};
    for (final e in list.where((e) => s.cat(e.cat).type == 'investment')) {
      final k = e.sub.isEmpty ? s.cat(e.cat).name : e.sub;
      invBySub[k] = (invBySub[k] ?? 0) + e.amt;
    }
    final subKeys = invBySub.keys.toList()..sort((a, b) => invBySub[b]!.compareTo(invBySub[a]!));
    final invSeries = monthlySeries(s, endM, 12, (e) => s.cat(e.cat).type == 'investment');
    final base = invAll.where((e) => e.date.compareTo('${ym(DateTime(endM.year, endM.month - 11))}-01') < 0).fold<double>(0, (a, e) => a + e.amt);
    var run = base;
    final cum = [for (final v in invSeries) run += v];

    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 40), children: [
        Text('Insights.', style: heavy(p.ink, 28)),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final x in const [['month', 'This month'], ['last', 'Last month'], ['year', 'This year'], ['all', 'All time']])
              Padding(padding: const EdgeInsets.only(right: 8, bottom: 4), child: Chip2(x[1], preset == x[0], () => setState(() { preset = x[0]; sel = null; }), shadow: 0)),
            Padding(
              padding: const EdgeInsets.only(right: 8, bottom: 4),
              child: Chip2(preset == 'custom' && custom != null ? rangeLabel(custom!) : 'Custom', preset == 'custom', () async {
                final d = await showDateRangePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime(2100), initialDateRange: r);
                if (d != null) setState(() { custom = d; preset = 'custom'; sel = null; });
              }, shadow: 0),
            ),
          ]),
        ),
        const SizedBox(height: 4),
        Text(rangeLabel(r), style: mono(p.mute, size: 11, w: FontWeight.w500, ls: 0)),
        const SizedBox(height: 12),
        _card(p, 'Overview', Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            StatTile(p.green, Colors.white, short(inc), 'Income'),
            StatTile(p.pink, p.pinkInk, short(spent), 'Spent'),
            StatTile(p.mint, p.mintInk, short(inv), 'Invested'),
            StatTile(p.grey, p.ink, inc > 0 ? short(inc - spent - inv) : '–', 'Left'),
          ]),
          const SizedBox(height: 12),
          Text('Spent vs previous period: ${pctChange(spent, prevSpent)}${rate != null ? '   ·   Savings rate: ${rate.toStringAsFixed(0)}%' : ''}',
              style: TextStyle(color: p.mute, fontSize: 13)),
        ])),
        _card(p, 'Where it goes', Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 9, runSpacing: 9, children: [
            for (final t in catTypes) Chip2(typeNames[t]!, type == t, () => setState(() { type = t; sel = null; })),
          ]),
          const SizedBox(height: 8),
          if (keys.isEmpty)
            const EmptyCard('📭', 'Nothing here yet', 'No entries of this type in the selected period.')
          else ...[
            Donut(
              values: [for (final k in keys) byCat[k]!],
              colors: [for (final k in keys) s.cat(k).color],
              selected: sIdx,
              onTap: (i) => setState(() => sel = sel == i ? null : i),
              center: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(sIdx == null ? typeNames[type]! : s.cat(keys[sIdx]).name, style: mono(p.mute, size: 11)),
                Text(money(sIdx == null ? typeTotal : byCat[keys[sIdx]]!), style: heavy(p.ink, 18)),
              ]),
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < keys.length; i++)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryDetailPage(s, keys[i], r))),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(children: [
                    Container(width: 14, height: 14, decoration: BoxDecoration(color: s.cat(keys[i]).color, border: Border.all(color: p.ink, width: 1.5), borderRadius: BorderRadius.circular(4))),
                    const SizedBox(width: 10),
                    Expanded(child: Text('${s.cat(keys[i]).icon} ${s.cat(keys[i]).name}', style: TextStyle(fontWeight: i == sIdx ? FontWeight.w800 : FontWeight.w500, color: p.ink))),
                    Text(money(byCat[keys[i]]!), style: TextStyle(fontWeight: FontWeight.w700, color: p.ink)),
                    SizedBox(width: 48, child: Text('${(byCat[keys[i]]! / typeTotal * 100).toStringAsFixed(0)}%', textAlign: TextAlign.right, style: mono(p.mute, size: 12, ls: 0))),
                    Text(' ›', style: TextStyle(color: p.mute)),
                  ]),
                ),
              ),
            Text('Tap a slice to highlight it, tap a row for details.', style: TextStyle(color: p.mute, fontSize: 12)),
          ],
        ])),
        _card(p, 'Trend · last $n months', Column(children: [
          LineChart(series: trend, labels: monthLabels(endM, n), height: 160),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (final x in [['Spent', p.red], ['Income', p.green], ['Invested', const Color(0xFF8B5CF6)]])
              Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Row(children: [
                Container(width: 10, height: 10, color: x[1] as Color), const SizedBox(width: 5),
                Text(x[0] as String, style: TextStyle(fontSize: 12, color: p.ink)),
              ])),
          ]),
        ])),
        _card(p, 'Spending by weekday', wdMax <= 0
            ? Text('No spending in this period.', style: TextStyle(color: p.mute))
            : Column(children: [for (var i = 0; i < 7; i++) HBar(weekdays[i], wd[i], wdMax, p.red, short(wd[i]))])),
        _card(p, 'Top spends', topNotes.isEmpty
            ? Text('No spending in this period.', style: TextStyle(color: p.mute))
            : Column(children: [
                for (final k in topNotes.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(children: [
                      Expanded(child: Text(noteLabel[k]!, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, color: p.ink))),
                      Text('${noteCnt[k]}×  ', style: mono(p.mute, size: 11, ls: 0)),
                      Text(money(notes[k]!), style: TextStyle(fontWeight: FontWeight.w700, color: p.ink)),
                    ]),
                  ),
              ])),
        _card(p, 'Investments', invAll.isEmpty
            ? Text('No investments logged yet. Add entries in an Invest category to see growth here.', style: TextStyle(color: p.mute))
            : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Invested so far', style: TextStyle(color: p.mute, fontSize: 13)),
                Text(money(invAll.fold<double>(0, (a, e) => a + e.amt)), style: heavy(p.ink, 28)),
                const SizedBox(height: 12),
                Text('SPLIT IN THIS PERIOD', style: mono(p.mute, size: 11, w: FontWeight.w600)),
                const SizedBox(height: 8),
                if (subKeys.isEmpty) Text('Nothing invested in this period.', style: TextStyle(color: p.mute))
                else for (final k in subKeys) HBar(k, invBySub[k]!, invBySub[subKeys.first]!, const Color(0xFF8B5CF6), short(invBySub[k]!)),
                const SizedBox(height: 12),
                Text('GROWTH · CUMULATIVE, LAST 12 MONTHS', style: mono(p.mute, size: 11, w: FontWeight.w600)),
                const SizedBox(height: 8),
                LineChart(series: [LineSeries(cum, const Color(0xFF8B5CF6))], labels: monthLabels(endM, 12), height: 140),
              ])),
      ]),
    );
  }
}

// ---------- per-category detail ----------
class CategoryDetailPage extends StatelessWidget {
  final AppStore s;
  final String id;
  final DateTimeRange range;
  const CategoryDetailPage(this.s, this.id, this.range, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: s, builder: (context, _) => _body(context));

  Widget _body(BuildContext context) {
    final p = Pal.of(context);
    final c = s.cat(id);
    final list = entriesIn(s, range).where((e) => e.cat == id).toList();
    final prevTotal = entriesIn(s, prevRange(range)).where((e) => e.cat == id).fold<double>(0, (a, e) => a + e.amt);
    final total = list.fold<double>(0, (a, e) => a + e.amt);
    final today = DateTime.now();
    final end = range.end.isAfter(today) ? today : range.end;
    final days = end.difference(range.start).inDays + 1 < 1 ? 1 : end.difference(range.start).inDays + 1;
    final avgEntry = list.isEmpty ? 0.0 : total / list.length;
    final trend = monthlySeries(s, DateTime(range.end.year, range.end.month), 6, (e) => e.cat == id);
    final bySub = <String, double>{};
    for (final e in list) { final k = e.sub.isEmpty ? 'No type' : e.sub; bySub[k] = (bySub[k] ?? 0) + e.amt; }
    final subKeys = bySub.keys.toList()..sort((a, b) => bySub[b]!.compareTo(bySub[a]!));
    final big = List<Entry>.from(list)..sort((a, b) => b.amt.compareTo(a.amt));
    final oneMonth = range.start.year == range.end.year && range.start.month == range.end.month;
    final budget = s.budgets[id];

    return subPage(context, '${c.name}.', [
      Brut(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 44, height: 44, alignment: Alignment.center,
              decoration: BoxDecoration(color: c.color, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.ink, width: 2.5)),
              child: Text(c.icon, style: const TextStyle(fontSize: 22)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(typeNames[c.type] ?? '', style: mono(typeColor(p, c.type), size: 11)),
              Text(rangeLabel(range), style: mono(p.mute, size: 11, w: FontWeight.w500, ls: 0)),
            ])),
          ]),
          const SizedBox(height: 12),
          FittedBox(child: Text(money(total), style: heavy(p.ink, 38))),
          const SizedBox(height: 4),
          Text('vs previous period: ${pctChange(total, prevTotal)}', style: TextStyle(color: p.mute, fontSize: 13)),
          const SizedBox(height: 12),
          Row(children: [
            StatTile(p.grey, p.ink, '${list.length}', 'Entries'),
            StatTile(p.mint, p.mintInk, short(avgEntry), 'Avg / entry'),
            StatTile(p.pink, p.pinkInk, short(total / days), 'Avg / day'),
          ]),
          if (budget != null && oneMonth && c.type == 'expense') ...[
            const SizedBox(height: 14),
            Text('BUDGET ${money(total)} OF ${money(budget)}', style: mono(p.mute, size: 11, w: FontWeight.w600)),
            const SizedBox(height: 6),
            HBar('', total, budget, total / budget >= .9 ? p.red : p.green, '${(total / budget * 100).toStringAsFixed(0)}%'),
          ],
        ]),
      ),
      const SectionDiv('Trend · 6 months'),
      Brut(child: LineChart(series: [LineSeries(trend, c.color == const Color(0xFFDDDDDD) ? p.red : typeColor(p, c.type))], labels: monthLabels(DateTime(range.end.year, range.end.month), 6), height: 150)),
      if (subKeys.isNotEmpty) ...[
        const SectionDiv('By type'),
        Brut(child: Column(children: [for (final k in subKeys) HBar(k, bySub[k]!, bySub[subKeys.first]!, c.color, short(bySub[k]!))])),
      ],
      const SectionDiv('Biggest entries'),
      if (big.isEmpty) const EmptyCard('📭', 'No entries', 'Nothing in this category for the selected period.')
      else ...[
        for (final e in big.take(5)) EntryTile(s, e, swipe: false, onTap: () => showEntrySheet(context, s, edit: e)),
        Align(
          alignment: Alignment.centerLeft,
          child: Chip2('View all ${list.length} entries ›', false, () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => Scaffold(body: TransactionsPage(s, initialCat: id, initialRange: range, back: true))))),
        ),
      ],
    ]);
  }
}
