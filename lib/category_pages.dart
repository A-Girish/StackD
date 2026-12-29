import 'package:characters/characters.dart';
import 'package:flutter/material.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';

const _emojiPicks = [
  '🍔', '🍕', '☕', '🛒', '🚌', '🚗', '✈️', '⛽', '🏠', '🧾', '💡', '📱', '🎬', '🎮', '🎓', '📚', '💊', '🏥', '🐶', '🎁',
  '👕', '🛍️', '💇', '🏋️', '💸', '💰', '💼', '📈', '🐷', '🛠️', '💻', '🧮', '🧒', '🎒', '🍺', '🎵', '🧴', '🔧', '🌴', '❤️',
];

/// Manage every category: reorder, edit, hide, delete, add.
class CategoriesPage extends StatelessWidget {
  final AppStore s;
  const CategoriesPage(this.s, {super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: s,
        builder: (context, _) {
          final p = Pal.of(context);
          return Scaffold(
            appBar: AppBar(
              title: Text('Categories.', style: heavy(p.ink, 24)),
              leading: Padding(padding: const EdgeInsets.all(6), child: SqBtn('‹', () => Navigator.pop(context))),
              leadingWidth: 56,
            ),
            body: SafeArea(
              child: ReorderableListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                buildDefaultDragHandles: false,
                onReorder: s.reorderCats,
                header: Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Drag the handle to reorder. Tap a category to edit it. Every category can be renamed, recoloured, hidden or deleted.', style: TextStyle(color: p.mute)),
                    const SizedBox(height: 12),
                    Chip2('＋ New category', false, () => Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryEditorPage(s)))),
                  ]),
                ),
                children: [
                  for (var i = 0; i < s.cats.length; i++)
                    Padding(
                      key: ValueKey(s.cats[i].id),
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Opacity(
                        opacity: s.cats[i].hidden ? .5 : 1,
                        child: Brut(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CategoryEditorPage(s, id: s.cats[i].id))),
                          child: Row(children: [
                            Container(
                              width: 40, height: 40, alignment: Alignment.center,
                              decoration: BoxDecoration(color: s.cats[i].color, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.ink, width: 2.5)),
                              child: Text(s.cats[i].icon, style: const TextStyle(fontSize: 20)),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(s.cats[i].name, style: TextStyle(fontWeight: FontWeight.w700, color: p.ink)),
                              Text('${typeNames[s.cats[i].type]}${s.cats[i].subs.isNotEmpty ? ' · ${s.cats[i].subs.length} types' : ''}${s.cats[i].hidden ? ' · hidden' : ''}',
                                  style: mono(p.mute, size: 11, w: FontWeight.w500, ls: 0)),
                            ])),
                            ReorderableDragStartListener(index: i, child: Padding(padding: const EdgeInsets.all(6), child: Icon(Icons.drag_handle, color: p.ink))),
                          ]),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );
}

/// Create or edit a category. Pops with the category id when saved.
class CategoryEditorPage extends StatefulWidget {
  final AppStore s;
  final String? id;
  final String? initialType;
  const CategoryEditorPage(this.s, {super.key, this.id, this.initialType});
  @override
  State<CategoryEditorPage> createState() => _CatEditorState();
}

class _CatEditorState extends State<CategoryEditorPage> {
  final nameC = TextEditingController(), iconC = TextEditingController(), subC = TextEditingController();
  String hex = palette[0], type = 'expense', err = '';
  List<String> subs = [];
  bool hidden = false, pinned = false;
  AppStore get s => widget.s;

  @override
  void initState() {
    super.initState();
    if (widget.id != null) {
      final c = s.cat(widget.id!);
      nameC.text = c.name; iconC.text = c.icon; hex = c.hex; type = c.type; subs = List.of(c.subs); hidden = c.hidden; pinned = c.pinned;
    } else {
      hex = palette[s.cats.length % palette.length];
      type = widget.initialType ?? 'expense';
    }
  }

  @override
  void dispose() {
    nameC.dispose(); iconC.dispose(); subC.dispose();
    super.dispose();
  }

  void _save() {
    final n = nameC.text.trim();
    if (n.isEmpty) { setState(() => err = 'Enter a name.'); return; }
    if (s.catNameTaken(n, except: widget.id)) { setState(() => err = 'That name is already used.'); return; }
    final t = iconC.text.trim();
    final c = Cat(widget.id ?? s.newCatId(), n, t.isEmpty ? '🏷️' : t.characters.first, hex, type: type, subs: subs, hidden: hidden, pinned: pinned);
    widget.id == null ? s.addCat(c) : s.updateCat(c);
    Navigator.pop(context, c.id);
  }

  void _addSub() {
    final t = subC.text.trim();
    if (t.isEmpty || subs.any((x) => x.toLowerCase() == t.toLowerCase())) return;
    setState(() { subs.add(t); subC.clear(); });
  }

  Future<void> _delete() async {
    final n = s.catUsage(widget.id!);
    if (n > 0) {
      setState(() => err = 'This category is used by $n entries or bills, so it cannot be deleted. Turn on "Hide" instead.');
      return;
    }
    if (await confirm(context, 'Delete this category?')) {
      s.deleteCat(widget.id!);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return subPage(context, widget.id == null ? 'New category.' : 'Edit category.', [
      const Label('Name'),
      TextField(controller: nameC, maxLength: 24, decoration: inputDeco(p, 'e.g. Movies').copyWith(counterText: '')),
      const Label('Emoji (pick one or type any emoji)'),
      TextField(controller: iconC, decoration: inputDeco(p, '🎬'), style: const TextStyle(fontSize: 22), onChanged: (_) => setState(() {})),
      const SizedBox(height: 10),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final e in _emojiPicks)
          GestureDetector(
            onTap: () => setState(() => iconC.text = e),
            child: Container(
              width: 40, height: 40, alignment: Alignment.center,
              decoration: BoxDecoration(color: iconC.text == e ? p.ink.withOpacity(.15) : Colors.transparent, borderRadius: BorderRadius.circular(10), border: Border.all(color: iconC.text == e ? p.ink : Colors.transparent, width: 2)),
              child: Text(e, style: const TextStyle(fontSize: 22)),
            ),
          ),
      ]),
      const Label('Colour'),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final h in palette)
          GestureDetector(
            onTap: () => setState(() => hex = h),
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(color: hexColor(h), shape: BoxShape.circle, border: Border.all(color: p.ink, width: hex == h ? 4 : 1.5)),
            ),
          ),
      ]),
      const Label('Type'),
      Wrap(spacing: 9, runSpacing: 9, children: [
        for (final t in catTypes) Chip2(typeNames[t]!, type == t, () => setState(() => type = t)),
      ]),
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text('Spend = money going out. Invest = money put into SIP, stocks, FD, gold. Income = money coming in. Changing the type also updates past entries.',
            style: TextStyle(color: p.mute, fontSize: 12)),
      ),
      const Label('Sub-types (optional)'),
      Wrap(spacing: 9, runSpacing: 9, children: [
        for (final t in subs) Chip2('$t ×', false, () => setState(() => subs.remove(t))),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: TextField(controller: subC, decoration: inputDeco(p, 'e.g. Electricity'), onSubmitted: (_) => _addSub())),
        const SizedBox(width: 8),
        SqBtn('＋', _addSub),
      ]),
      const Label('Visibility'),
      Align(alignment: Alignment.centerLeft, child: Chip2(hidden ? 'Hidden (tap to show)' : 'Shown (tap to hide)', hidden, () => setState(() => hidden = !hidden))),
      if (type != 'income') ...[
        const Label('Home screen'),
        Align(alignment: Alignment.centerLeft, child: Chip2(pinned ? '📌 Always show on Home' : 'Auto (shown when among your top spends)', pinned, () => setState(() => pinned = !pinned))),
      ],
      SizedBox(height: 40, child: Padding(padding: const EdgeInsets.only(top: 12), child: Text(err, style: const TextStyle(color: Color(0xFFD6453D), fontSize: 13)))),
      Row(children: [
        if (widget.id != null) ...[Expanded(flex: 10, child: BigBtn('Delete', _delete)), const SizedBox(width: 12)],
        Expanded(flex: 14, child: BigBtn('Save ›', _save, go: true)),
      ]),
    ]);
  }
}
