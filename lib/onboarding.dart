import 'package:flutter/material.dart';
import 'models.dart';
import 'store.dart';
import 'theme.dart';

/// First-run setup: pick a starter set of categories and a currency.
class OnboardingPage extends StatefulWidget {
  final AppStore s;
  const OnboardingPage(this.s, {super.key});
  @override
  State<OnboardingPage> createState() => _OnboardingState();
}

class _OnboardingState extends State<OnboardingPage> {
  String pack = 'Working professional', cur = '₹';

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final packs = starterPacks();
    return Scaffold(
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Text('Welcome to', style: TextStyle(fontSize: 16, color: p.mute)),
          Text('Stackd.', style: heavy(p.ink, 40)),
          const SizedBox(height: 6),
          Text('Track spending, investments and income. Offline, no ads, no login. Pick a starting set of categories. You can change everything later.', style: TextStyle(color: p.mute)),
          const Label('Starter categories'),
          for (final k in packs.keys)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Brut(
                color: pack == k ? p.ink : p.card, onTap: () => setState(() => pack = k),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(k, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: pack == k ? p.card : p.ink)),
                  const SizedBox(height: 4),
                  Text(packs[k]!.isEmpty ? 'No categories. Create your own.' : packs[k]!.map((c) => '${c.icon} ${c.name}').join('   '),
                      style: TextStyle(fontSize: 13, color: pack == k ? p.card.withOpacity(.8) : p.mute)),
                ]),
              ),
            ),
          const Label('Currency'),
          Wrap(spacing: 9, runSpacing: 9, children: [
            for (final c in const ['₹', r'$', '€', '£', '¥']) Chip2(c, cur == c, () => setState(() => cur = c)),
          ]),
          const SizedBox(height: 28),
          BigBtn('Get started ›', () => widget.s.completeOnboarding(pack, cur), go: true),
        ]),
      ),
    );
  }
}
