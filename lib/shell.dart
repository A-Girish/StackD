import 'package:flutter/material.dart';
import 'entry_sheet.dart';
import 'fx.dart';
import 'home_page.dart';
import 'insights_page.dart';
import 'store.dart';
import 'theme.dart';
import 'transactions_page.dart';

class Shell extends StatefulWidget {
  final AppStore s;
  const Shell(this.s, {super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int i = 0;

  Widget _nav(Pal p, int idx, String icon, String label) {
    final on = i == idx;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (i != idx) Fx.tap();
          setState(() => i = idx);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: on ? 1.08 : 1,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutBack,
                child: Brut(
                  radius: 14, shadow: on ? 3 : 0, border: on ? 2.5 : 0, color: on ? p.ink : Colors.transparent,
                  pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(icon, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 6),
                    Text(label, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: on ? p.card : p.ink)),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final s = widget.s;
    return Scaffold(
      body: IndexedStack(index: i, children: [
        HomePage(s, onSeeAll: () => setState(() => i = 2)),
        InsightsPage(s),
        TransactionsPage(s),
      ]),
      floatingActionButton: i == 1
          ? null
          : GestureDetector(
              onTap: () {
                Fx.light();
                showEntrySheet(context, s);
              },
              child: SizedBox(
                width: 62, height: 62,
                child: Brut(radius: 18, color: p.red, pad: EdgeInsets.zero,
                    child: const Center(child: Text('+', style: TextStyle(fontSize: 34, color: Colors.white, height: 1)))),
              ),
            ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(color: p.card, border: Border(top: BorderSide(color: p.ink, width: 2.5))),
        child: SafeArea(top: false, child: Row(children: [_nav(p, 0, '🏠', 'Home'), _nav(p, 1, '📊', 'Insights'), _nav(p, 2, '🧾', 'History')])),
      ),
    );
  }
}
