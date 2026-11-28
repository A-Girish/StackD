import 'package:material_ui/material_ui.dart';
import 'entry_sheet.dart';
import 'models.dart';
import 'settings_pages.dart';
import 'store.dart';
import 'theme.dart';
import 'util.dart';

class HomePage extends StatelessWidget {
  final AppStore s;
  const HomePage(this.s, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final items = s.monthEntries;
    final tot = <String, double>{};
    final cnt = <String, int>{};
    double spent = 0, inv = 0;
    for (final e in items) {
      tot[e.cat] = (tot[e.cat] ?? 0) + e.amt;
      cnt[e.cat] = (cnt[e.cat] ?? 0) + 1;
      if (e.cat == 'investments') { inv += e.amt; } else { spent += e.amt; }
    }
    String? top;
    for (final c in s.cats) {
      if (c.id != 'investments' && (tot[c.id] ?? 0) > 0 && (top == null || tot[c.id]! > tot[top]!)) top = c.id;
    }
    final days = items.map((e) => e.date).toSet().length;
    final now = DateTime.now();
    final due = s.rules.where((r) {
      final df = r.day - now.day;
      return r.last != ym(now) && df >= 0 && df <= 3;
    });

    return Scaffold(
      floatingActionButton: GestureDetector(
        onTap: () => showEntrySheet(context, s),
        child: SizedBox(
          width: 62, height: 62,
          child: Brut(radius: 18, color: p.red, pad: EdgeInsets.zero,
              child: const Center(child: Text('+', style: TextStyle(fontSize: 34, color: Colors.white, height: 1)))),
        ),
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 110), children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Row(children: [
              Container(
                width: 34, height: 34, alignment: Alignment.center,
                decoration: BoxDecoration(color: p.red, borderRadius: BorderRadius.circular(9), border: Border.all(color: p.ink, width: 2)),
                child: const Text('₹', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
              ),
              const SizedBox(width: 10),
              Text('Stackd', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: p.ink)),
            ]),
            Text('EXPENSE TRACKER', style: mono(p.mute, size: 11, w: FontWeight.w500, ls: 1.8)),
          ]),
          const SizedBox(height: 18),
          Brut(
            color: p.panel, radius: 26, shadow: 7, pad: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Tag('Stackd', red: true),
                Row(children: [
                  SqBtn('‹', s.prevMonth),
                  SizedBox(width: 70, child: Center(child: Text(monthLabel(s.view), style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: p.ink)))),
                  SqBtn('›', s.nextMonth),
                  const SizedBox(width: 8),
                  SqBtn('⚙', () => Navigator.push(context, MaterialPageRoute(builder: (_) => SettingsPage(s)))),
                ]),
              ]),
              const SizedBox(height: 12),
              _summary(p, spent, inv, items.length, top, days),
              for (final r in due)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Brut(color: p.pink, child: Text('Due soon: ${r.name} ${inr(r.amt)} on day ${r.day}',
                      style: TextStyle(fontWeight: FontWeight.w600, color: p.pinkInk))),
                ),
              _div(p, 'Categories · ${s.cats.length}'),
              _catGrid(context, p, tot, cnt),
              _div(p, 'Trends'),
              _chart(p),
              _div(p, '${s.filter == null ? 'Entries' : s.cat(s.filter!).name} · ${_shown().length}'),
              _search(p),
              ..._entryRows(context, p),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _div(Pal p, String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 12),
        child: Row(children: [
          Expanded(child: Divider(color: p.mute.withValues(alpha: .4), thickness: 2)),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Tag(t)),
          Expanded(child: Divider(color: p.mute.withValues(alpha: .4), thickness: 2)),
        ]),
      );

  Widget _tile(Color bg, Color fg, String big, String small) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Brut(color: bg, radius: 14, shadow: 3, pad: const EdgeInsets.symmetric(vertical: 9, horizontal: 2),
              child: Column(children: [
                FittedBox(child: Text(big, style: heavy(fg, 17))),
                const SizedBox(height: 3),
                Text(small.toUpperCase(), style: mono(fg, size: 9, w: FontWeight.w600, ls: 1)),
              ])),
        ),
      );

  Widget _summary(Pal p, double spent, double inv, int n, String? top, int days) {
    return Brut(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('TOTAL SPENT · THIS MONTH', style: mono(p.mute, size: 11, w: FontWeight.w600)),
        const SizedBox(height: 8),
        FittedBox(child: Text(inr(spent), style: heavy(p.ink, 40))),
        const SizedBox(height: 14),
        Row(children: [
          _tile(p.green, Colors.white, short(inv), 'Invested'),
          _tile(p.pink, p.pinkInk, '$n', 'Entries'),
          _tile(p.mint, p.mintInk, top == null ? '–' : s.cat(top).icon, 'Top'),
          _tile(p.grey, p.ink, days == 0 ? '–' : short(spent / days), 'Per day'),
        ]),
        const SizedBox(height: 14),
        Container(height: 2, color: p.mute.withValues(alpha: .3)),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            Padding(padding: const EdgeInsets.only(right: 8, bottom: 4), child: Chip2('All', s.filter == null, () => s.setFilter(s.filter), shadow: 0)),
            for (final c in s.cats)
              Padding(padding: const EdgeInsets.only(right: 8, bottom: 4), child: Chip2(c.name, s.filter == c.id, () => s.setFilter(c.id), shadow: 0)),
          ]),
        ),
      ]),
    );
  }

  Widget _catGrid(BuildContext context, Pal p, Map<String, double> tot, Map<String, int> cnt) {
    return LayoutBuilder(builder: (context, box) {
      final w = (box.maxWidth - 12) / 2;
      Widget card(Cat c) {
        final on = s.filter == c.id;
        final fg = on ? p.card : p.ink;
        final b = s.budgets[c.id];
        final pct = b == null ? 0.0 : (tot[c.id] ?? 0) / b;
        return SizedBox(
          width: w,
          child: Brut(
            color: on ? p.ink : p.card, onTap: () => s.setFilter(c.id),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 40, height: 40, alignment: Alignment.center,
                decoration: BoxDecoration(color: p.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.ink, width: 2.5)),
                child: Text(c.icon, style: const TextStyle(fontSize: 20)),
              ),
              const SizedBox(height: 10),
              FittedBox(child: Text(inr(tot[c.id] ?? 0), style: heavy(fg, 18))),
              Text('${c.name} · ${cnt[c.id] ?? 0}', style: mono(fg.withValues(alpha: .75), size: 11, w: FontWeight.w500, ls: 0)),
              if (b != null) ...[
                const SizedBox(height: 8),
                Container(
                  height: 8, decoration: BoxDecoration(color: p.bg, borderRadius: BorderRadius.circular(6), border: Border.all(color: p.ink, width: 2)),
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(widthFactor: pct.clamp(0.0, 1.0), child: Container(color: pct >= .9 ? p.red : p.green)),
                ),
                const SizedBox(height: 4),
                Text('Limit ${short(b)}', style: mono(fg.withValues(alpha: .75), size: 11, w: FontWeight.w500, ls: 0)),
              ],
            ]),
          ),
        );
      }

      return Wrap(spacing: 12, runSpacing: 12, children: [
        for (final c in s.cats) card(c),
        SizedBox(
          width: w,
          child: Brut(
            onTap: () => showCatSheet(context, s),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                width: 40, height: 40, alignment: Alignment.center,
                decoration: BoxDecoration(color: p.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.ink, width: 2.5)),
                child: const Text('＋', style: TextStyle(fontSize: 20)),
              ),
              const SizedBox(height: 10),
              Text('New', style: heavy(p.ink, 18)),
              Text('Add category', style: mono(p.mute, size: 11, w: FontWeight.w500, ls: 0)),
            ]),
          ),
        ),
      ]);
    });
  }

  Widget _chart(Pal p) {
    final vs = <double>[];
    final labels = <String>[];
    for (var i = 5; i >= 0; i--) {
      final d = DateTime(s.view.year, s.view.month - i);
      final k = ym(d);
      vs.add(s.entries.where((e) => e.date.startsWith(k) && e.cat != 'investments').fold<double>(0, (a, e) => a + e.amt));
      labels.add(monthLabel(d).substring(0, 3));
    }
    final nz = vs.where((x) => x > 0).toList();
    final mx = vs.fold<double>(1, (a, b) => b > a ? b : a);
    final hi = vs.fold<double>(0, (a, b) => b > a ? b : a);
    final avg = nz.isEmpty ? 0.0 : nz.fold<double>(0, (a, b) => a + b) / nz.length;
    final lo = nz.isEmpty ? 0.0 : nz.reduce((a, b) => a < b ? a : b);
    final invAll = s.entries.where((e) => e.cat == 'investments').fold<double>(0, (a, e) => a + e.amt);
    return Brut(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('SPENT · LAST 6 MONTHS', style: mono(p.mute, size: 11, w: FontWeight.w600)),
        const SizedBox(height: 12),
        SizedBox(
          height: 120,
          child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            for (var i = 0; i < 6; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Container(
                      height: 2 + 80 * vs[i] / mx,
                      decoration: BoxDecoration(color: p.red, border: Border.all(color: p.ink, width: 2), borderRadius: const BorderRadius.vertical(top: Radius.circular(6))),
                    ),
                    const SizedBox(height: 4),
                    Text(labels[i], style: mono(p.ink, size: 11, w: FontWeight.w600, ls: 0)),
                  ]),
                ),
              ),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          _tile(p.pink, p.pinkInk, short(hi), 'Highest'),
          _tile(p.grey, p.ink, short(avg), 'Average'),
          _tile(p.mint, p.mintInk, short(lo), 'Lowest'),
        ]),
        const SizedBox(height: 12),
        Text('INVESTED SO FAR · ${inr(invAll)}', style: mono(p.mute, size: 11, w: FontWeight.w600)),
      ]),
    );
  }

  Widget _search(Pal p) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(children: [
          Expanded(child: TextField(onChanged: s.setQuery, decoration: inputDeco(p, 'Search entries'))),
          const SizedBox(width: 8),
          Brut(
            radius: 14, shadow: 3, pad: const EdgeInsets.symmetric(horizontal: 10),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: s.sort, dropdownColor: p.card, style: TextStyle(color: p.ink, fontWeight: FontWeight.w600),
                items: const [
                  DropdownMenuItem(value: 'new', child: Text('Newest')),
                  DropdownMenuItem(value: 'high', child: Text('Highest')),
                  DropdownMenuItem(value: 'old', child: Text('Oldest')),
                ],
                onChanged: (v) => s.setSort(v ?? 'new'),
              ),
            ),
          ),
        ]),
      );

  List<Entry> _shown() {
    final q = s.query.trim().toLowerCase();
    final l = s.monthEntries.where((e) =>
        (s.filter == null || e.cat == s.filter) &&
        (q.isEmpty || '${e.note} ${e.sub} ${s.cat(e.cat).name}'.toLowerCase().contains(q))).toList();
    int byDate(Entry a, Entry b) => a.date.compareTo(b.date) != 0 ? a.date.compareTo(b.date) : a.id.compareTo(b.id);
    l.sort((a, b) => s.sort == 'high' ? b.amt.compareTo(a.amt) : s.sort == 'old' ? byDate(a, b) : byDate(b, a));
    return l;
  }

  List<Widget> _entryRows(BuildContext context, Pal p) {
    final shown = _shown();
    if (shown.isEmpty) {
      return [Brut(child: Center(child: Text('No entries found. Tap + to add one.', style: TextStyle(color: p.mute))))];
    }
    final rows = <Widget>[];
    var last = '';
    for (final e in shown) {
      if (s.sort != 'high' && e.date != last) {
        last = e.date;
        final sum = shown.where((x) => x.date == e.date).fold<double>(0, (a, x) => a + x.amt);
        rows.add(Padding(
          padding: const EdgeInsets.fromLTRB(2, 6, 2, 10),
          child: Text('${dayLabel(e.date).toUpperCase()} · ${inr(sum)}', style: mono(p.mute, size: 12)),
        ));
      }
      final c = s.cat(e.cat);
      rows.add(Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Dismissible(
          key: ValueKey(e.id),
          direction: DismissDirection.endToStart,
          confirmDismiss: (_) => confirm(context, 'Delete this entry?'),
          onDismissed: (_) => s.deleteEntry(e.id),
          background: Container(
            alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(color: p.red, borderRadius: BorderRadius.circular(18)),
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          child: Brut(
            onTap: () => showEntrySheet(context, s, edit: e),
            child: Row(children: [
              Container(
                width: 46, height: 46, alignment: Alignment.center,
                decoration: BoxDecoration(color: c.color, borderRadius: BorderRadius.circular(13), border: Border.all(color: p.ink, width: 2.5)),
                child: Text(c.icon, style: const TextStyle(fontSize: 21)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.note.isNotEmpty ? e.note : e.sub.isNotEmpty ? e.sub : c.name,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, color: p.ink)),
                  Text('${c.name}${e.sub.isNotEmpty ? ' · ${e.sub}' : ''} · ${dayLabel(e.date)}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: mono(p.mute, size: 12, w: FontWeight.w500, ls: 0)),
                ]),
              ),
              const SizedBox(width: 8),
              Text(inr(e.amt), style: heavy(p.ink, 17)),
            ]),
          ),
        ),
      ));
    }
    return rows;
  }
}
