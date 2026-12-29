import 'package:flutter/material.dart';
import 'fx.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';
import 'util.dart';

void showUndo(ScaffoldMessengerState m, AppStore s, Entry? e) {
  if (e == null) return;
  Fx.medium();
  m.clearSnackBars();
  m.showSnackBar(SnackBar(
    content: const Text('Entry yeeted 🗑️'),
    action: SnackBarAction(label: 'Undo', onPressed: () => s.restoreEntry(e)),
  ));
}

class SectionDiv extends StatelessWidget {
  final String text;
  const SectionDiv(this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 12),
      child: Row(children: [
        Expanded(child: Divider(color: p.mute.withOpacity(.4), thickness: 2)),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Tag(text)),
        Expanded(child: Divider(color: p.mute.withOpacity(.4), thickness: 2)),
      ]),
    );
  }
}

class StatTile extends StatelessWidget {
  final Color bg, fg;
  final String big, small;
  const StatTile(this.bg, this.fg, this.big, this.small, {super.key});
  @override
  Widget build(BuildContext context) => Expanded(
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
}

/// Horizontal bar row used in breakdown lists.
class HBar extends StatelessWidget {
  final String label, trailing;
  final double value, max;
  final Color color;
  const HBar(this.label, this.value, this.max, this.color, this.trailing, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(children: [
        SizedBox(width: 84, child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: p.ink))),
        Expanded(
          child: Container(
            height: 14,
            decoration: BoxDecoration(color: p.bg, borderRadius: BorderRadius.circular(6), border: Border.all(color: p.ink, width: 1.5)),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(widthFactor: max <= 0 ? 0 : (value / max).clamp(0.0, 1.0), child: Container(color: color)),
          ),
        ),
        SizedBox(width: 78, child: Text(trailing, textAlign: TextAlign.right, style: mono(p.ink, size: 11, w: FontWeight.w600, ls: 0))),
      ]),
    );
  }
}

class EmptyCard extends StatelessWidget {
  final String emoji, title, body;
  const EmptyCard(this.emoji, this.title, this.body, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Brut(
      child: Column(children: [
        Text(emoji, style: const TextStyle(fontSize: 34)),
        const SizedBox(height: 6),
        Text(title, style: heavy(p.ink, 16)),
        const SizedBox(height: 4),
        Text(body, textAlign: TextAlign.center, style: TextStyle(color: p.mute)),
      ]),
    );
  }
}

class EntryTile extends StatelessWidget {
  final AppStore s;
  final Entry e;
  final VoidCallback onTap;
  final bool swipe;
  const EntryTile(this.s, this.e, {super.key, required this.onTap, this.swipe = true});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final c = s.cat(e.cat);
    final inc = c.type == 'income';
    final tile = Brut(
      onTap: onTap,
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
            Text(c.type == 'transfer' ? '${s.acc(e.acc).name} → ${s.acc(e.to).name} · ${dayLabel(e.date)}' : '${c.name}${e.sub.isNotEmpty ? ' · ${e.sub}' : ''} · ${s.acc(e.acc).name} · ${dayLabel(e.date)}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: mono(p.mute, size: 11, w: FontWeight.w500, ls: 0)),
          ]),
        ),
        const SizedBox(width: 8),
        Text('${inc ? '+' : ''}${money(e.amt)}', style: heavy(inc ? p.green : (c.type == 'transfer' ? p.mute : p.ink), 16)),
      ]),
    );
    final padded = Padding(padding: const EdgeInsets.only(bottom: 12), child: tile);
    if (!swipe) return PopIn(child: padded);
    return PopIn(child: Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Dismissible(
        key: ValueKey('e${e.id}'),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => showUndo(ScaffoldMessenger.of(context), s, s.deleteEntry(e.id)),
        background: Container(
          alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(color: p.red, borderRadius: BorderRadius.circular(18)),
          child: const Icon(Icons.delete, color: Colors.white),
        ),
        child: tile,
      ),
    ));
  }
}
