import 'package:flutter/material.dart';
import 'entry_sheet.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'util.dart';
import 'widgets.dart';

/// Full history with search, filters, sorting, paging and collapsible days.
class TransactionsPage extends StatefulWidget {
  final AppStore s;
  final String? initialCat;
  final Set<String>? initialCats;
  final DateTimeRange? initialRange;
  final bool back;
  const TransactionsPage(this.s, {super.key, this.initialCat, this.initialCats, this.initialRange, this.back = false});
  @override
  State<TransactionsPage> createState() => _TxState();
}

class _TxState extends State<TransactionsPage> {
  String q = '', preset = 'all', sort = 'new';
  final cats = <String>{}, accs = <String>{}, collapsed = <String>{};
  double? minA, maxA;
  DateTimeRange? range;
  int limit = 30;
  AppStore get s => widget.s;

  @override
  void initState() {
    super.initState();
    if (widget.initialCat != null) cats.add(widget.initialCat!);
    if (widget.initialCats != null) cats.addAll(widget.initialCats!);
    if (widget.initialRange != null) { range = widget.initialRange; preset = 'custom'; }
  }

  void _preset(String pr) {
    final n = DateTime.now();
    setState(() {
      preset = pr;
      limit = 30;
      range = switch (pr) {
        '7d' => DateTimeRange(start: n.subtract(const Duration(days: 6)), end: n),
        'month' => DateTimeRange(start: DateTime(n.year, n.month, 1), end: DateTime(n.year, n.month + 1, 0)),
        'year' => DateTimeRange(start: DateTime(n.year, 1, 1), end: DateTime(n.year, 12, 31)),
        _ => null,
      };
    });
  }

  List<Entry> _filtered() {
    final qq = q.trim().toLowerCase();
    final l = s.entries.where((e) {
      if (cats.isNotEmpty && !cats.contains(e.cat)) return false;
      if (accs.isNotEmpty && !accs.contains(e.acc)) return false;
      if (minA != null && e.amt < minA!) return false;
      if (maxA != null && e.amt > maxA!) return false;
      if (range != null && (e.date.compareTo(ymd(range!.start)) < 0 || e.date.compareTo(ymd(range!.end)) > 0)) return false;
      if (qq.isNotEmpty && !'${e.note} ${e.sub} ${s.cat(e.cat).name} ${s.acc(e.acc).name}'.toLowerCase().contains(qq)) return false;
      return true;
    }).toList();
    int byDate(Entry a, Entry b) => a.date.compareTo(b.date) != 0 ? a.date.compareTo(b.date) : a.id.compareTo(b.id);
    l.sort((a, b) => switch (sort) {
          'old' => byDate(a, b),
          'high' => b.amt.compareTo(a.amt),
          'low' => a.amt.compareTo(b.amt),
          _ => byDate(b, a),
        });
    return l;
  }

  void _filterSheet() {
    final p = Pal.of(context);
    showModalBottomSheet(
      context: context, isScrollControlled: true, useSafeArea: true, backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(builder: (ctx, set) {
        void both(VoidCallback f) { f(); set(() {}); setState(() {}); }
        return Container(
          decoration: BoxDecoration(color: p.card, border: Border.all(color: p.ink, width: 2.5), borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
          padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [SqBtn('‹', () => Navigator.pop(ctx)), const SizedBox(width: 12), Text('Filters.', style: heavy(p.ink, 24))]),
              const Label('Categories'),
              Wrap(spacing: 9, runSpacing: 9, children: [
                for (final c in s.cats) Chip2('${c.icon} ${c.name}', cats.contains(c.id), () => both(() { cats.contains(c.id) ? cats.remove(c.id) : cats.add(c.id); limit = 30; })),
              ]),
              const Label('Accounts'),
              Wrap(spacing: 9, runSpacing: 9, children: [
                for (final a in s.accounts) Chip2('${a.icon} ${a.name}', accs.contains(a.id), () => both(() { accs.contains(a.id) ? accs.remove(a.id) : accs.add(a.id); limit = 30; })),
              ]),
              const Label('Amount range'),
              Row(children: [
                Expanded(child: TextField(
                  controller: TextEditingController(text: minA?.toString() ?? ''), keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: inputDeco(p, 'Min'), onChanged: (v) => setState(() => minA = double.tryParse(v)))),
                const SizedBox(width: 8),
                Expanded(child: TextField(
                  controller: TextEditingController(text: maxA?.toString() ?? ''), keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: inputDeco(p, 'Max'), onChanged: (v) => setState(() => maxA = double.tryParse(v)))),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: BigBtn('Clear all', () => both(() { cats.clear(); accs.clear(); minA = null; maxA = null; }))),
                const SizedBox(width: 12),
                Expanded(child: BigBtn('Done', () => Navigator.pop(ctx), go: true)),
              ]),
            ]),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final all = _filtered();
    final shown = all.take(limit).toList();
    final spent = s.sumType(all, 'expense'), inc = s.sumType(all, 'income'), inv = s.sumType(all, 'investment');
    final grouped = sort == 'new' || sort == 'old';
    final rows = <Widget>[];
    var last = '';
    for (final e in shown) {
      if (grouped && e.date != last) {
        last = e.date;
        final day = all.where((x) => x.date == e.date);
        final ds = s.sumType(day, 'expense'), di = s.sumType(day, 'income');
        final isC = collapsed.contains(e.date);
        rows.add(GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => isC ? collapsed.remove(e.date) : collapsed.add(e.date)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(2, 6, 2, 10),
            child: Row(children: [
              Text('${isC ? '▸' : '▾'} ${dayLabel(e.date).toUpperCase()}', style: mono(p.mute, size: 12)),
              const Spacer(),
              Text([if (ds > 0) 'spent ${money(ds)}', if (di > 0) 'in ${money(di)}'].join(' · '), style: mono(p.mute, size: 11, w: FontWeight.w500, ls: 0)),
            ]),
          ),
        ));
      }
      if (!(grouped && collapsed.contains(e.date))) {
        rows.add(EntryTile(s, e, onTap: () => showEntrySheet(context, s, edit: e)));
      }
    }
    final active = cats.length + accs.length + (minA != null ? 1 : 0) + (maxA != null ? 1 : 0);

    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 110), children: [
        Row(children: [
          if (widget.back) ...[SqBtn('‹', () => Navigator.pop(context)), const SizedBox(width: 12)],
          Text('History.', style: heavy(p.ink, 28)),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: TextField(onChanged: (v) => setState(() { q = v; limit = 30; }), decoration: inputDeco(p, 'Search notes, categories, accounts'))),
          const SizedBox(width: 8),
          SqBtn(active > 0 ? '$active' : '⚙', _filterSheet),
        ]),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            for (final x in const [['all', 'All time'], ['7d', '7 days'], ['month', 'This month'], ['year', 'This year']])
              Padding(padding: const EdgeInsets.only(right: 8, bottom: 4), child: Chip2(x[1], preset == x[0], () => _preset(x[0]), shadow: 0)),
            Padding(
              padding: const EdgeInsets.only(right: 8, bottom: 4),
              child: Chip2(preset == 'custom' && range != null ? '${ymd(range!.start)} → ${ymd(range!.end)}' : 'Custom', preset == 'custom', () async {
                final r = await showDateRangePicker(context: context, firstDate: DateTime(2020), lastDate: DateTime(2100), initialDateRange: range);
                if (r != null) setState(() { range = r; preset = 'custom'; limit = 30; });
              }, shadow: 0),
            ),
          ]),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: Text(
            '${all.length} ENTRIES${spent > 0 ? ' · SPENT ${money(spent)}' : ''}${inv > 0 ? ' · INVESTED ${money(inv)}' : ''}${inc > 0 ? ' · INCOME ${money(inc)}' : ''}',
            style: mono(p.mute, size: 11, w: FontWeight.w600, ls: .6))),
          DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: sort, dropdownColor: p.card, style: TextStyle(color: p.ink, fontWeight: FontWeight.w600),
              items: const [
                DropdownMenuItem(value: 'new', child: Text('Newest')),
                DropdownMenuItem(value: 'old', child: Text('Oldest')),
                DropdownMenuItem(value: 'high', child: Text('Highest')),
                DropdownMenuItem(value: 'low', child: Text('Lowest')),
              ],
              onChanged: (v) => setState(() { sort = v ?? 'new'; limit = 30; }),
            ),
          ),
        ]),
        const SizedBox(height: 10),
        if (all.isEmpty)
          const EmptyCard('🔍', 'Nothing found', 'Try a different search or clear the filters.')
        else ...[
          ...rows,
          if (shown.length < all.length)
            Align(alignment: Alignment.center, child: Chip2('Load more (${all.length - shown.length} left)', false, () => setState(() => limit += 30))),
        ],
      ]),
    );
  }
}
