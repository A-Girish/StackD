import 'package:flutter/material.dart';
import 'fx.dart';

/// Colour palette for the cream "card" look (light) and its dark twin.
class Pal {
  final Color bg, panel, card, ink, mute, red, green, mint, pink, grey, sh, pinkInk, mintInk;
  const Pal(this.bg, this.panel, this.card, this.ink, this.mute, this.red, this.green, this.mint,
      this.pink, this.grey, this.sh, this.pinkInk, this.mintInk);

  static const light = Pal(Color(0xFFEEE7D6), Color(0xFFD8D1BE), Color(0xFFFCF3DC), Color(0xFF14110F),
      Color(0xFF5F584C), Color(0xFFE0574B), Color(0xFF0B7B4B), Color(0xFFBFE8D2), Color(0xFFF8C9C4),
      Color(0xFFCDC6B3), Color(0xFF14110F), Color(0xFF9C2A20), Color(0xFF0B5C39));
  static const dark = Pal(Color(0xFF1B1916), Color(0xFF2B2722), Color(0xFF38322A), Color(0xFFF4ECD8),
      Color(0xFFB3A98F), Color(0xFFE0574B), Color(0xFF0B7B4B), Color(0xFF2D5A45), Color(0xFF6B3A35),
      Color(0xFF4A443A), Color(0xFF070605), Color(0xFFF8C9C4), Color(0xFFBFE8D2));

  static Pal of(BuildContext c) => Theme.of(c).brightness == Brightness.dark ? dark : light;
}

TextStyle mono(Color c, {double size = 11, FontWeight w = FontWeight.w700, double ls = 1.4}) =>
    TextStyle(fontFamily: 'monospace', fontSize: size, fontWeight: w, letterSpacing: ls, color: c);

TextStyle heavy(Color c, double size) =>
    TextStyle(fontSize: size, fontWeight: FontWeight.w900, color: c, height: 1.15);

ThemeData buildTheme(Brightness b) {
  final p = b == Brightness.dark ? Pal.dark : Pal.light;
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    scaffoldBackgroundColor: p.bg,
    colorScheme: ColorScheme.fromSeed(seedColor: p.red, brightness: b).copyWith(surface: p.card),
    appBarTheme: AppBarTheme(backgroundColor: p.bg, foregroundColor: p.ink, elevation: 0, scrolledUnderElevation: 0),
  );
}

/// A bordered card with a hard offset shadow. When tappable it squishes down and buzzes.
class Brut extends StatefulWidget {
  final Widget child;
  final Color? color;
  final double radius, shadow, border;
  final EdgeInsets pad;
  final VoidCallback? onTap;
  const Brut({super.key, required this.child, this.color, this.radius = 18, this.shadow = 4,
      this.border = 2.5, this.pad = const EdgeInsets.all(14), this.onTap});
  @override
  State<Brut> createState() => _BrutState();
}

class _BrutState extends State<Brut> {
  bool down = false;

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final p = Pal.of(context);
    final sh = down ? w.shadow * .25 : w.shadow;
    final off = w.shadow - sh;
    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      transform: Matrix4.translationValues(off, off, 0),
      padding: w.pad,
      decoration: BoxDecoration(
        color: w.color ?? p.card,
        borderRadius: BorderRadius.circular(w.radius),
        border: w.border > 0 ? Border.all(color: p.ink, width: w.border) : null,
        boxShadow: sh > 0 ? [BoxShadow(color: p.sh, offset: Offset(sh, sh), blurRadius: 0)] : null,
      ),
      child: w.child,
    );
    if (w.onTap == null) return box;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => down = true),
      onTapUp: (_) => setState(() => down = false),
      onTapCancel: () => setState(() => down = false),
      onTap: () {
        Fx.tap();
        w.onTap!();
      },
      child: box,
    );
  }
}

class Tag extends StatelessWidget {
  final String text;
  final bool red;
  const Tag(this.text, {super.key, this.red = false});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Brut(radius: 8, shadow: 2, pad: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        color: red ? p.red : p.card,
        child: Text(text.toUpperCase(), style: mono(red ? Colors.white : p.ink, size: 11, w: FontWeight.w800)));
  }
}

class SqBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const SqBtn(this.label, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return SizedBox(
      width: 38, height: 38,
      child: Brut(radius: 12, shadow: 3, pad: EdgeInsets.zero, onTap: onTap,
          child: Center(child: Text(label, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: p.ink)))),
    );
  }
}

/// Pill / chip. [shadow] 0 for flat filter pills.
class Chip2 extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback onTap;
  final double shadow;
  const Chip2(this.label, this.on, this.onTap, {super.key, this.shadow = 2});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Brut(radius: 20, shadow: shadow, border: 2.2, onTap: onTap,
        pad: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        color: on ? p.ink : p.card,
        child: Text(label, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: on ? p.card : p.ink)));
  }
}

class BigBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final bool go;
  const BigBtn(this.label, this.onTap, {super.key, this.go = false});
  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Brut(radius: 14, shadow: 4, onTap: onTap, color: go ? p.red : p.card,
        child: Center(child: Text(label.toUpperCase(), style: mono(go ? Colors.white : p.ink, size: 13, w: FontWeight.w900, ls: 1.2))));
  }
}

/// Small mono caption above a form field.
class Label extends StatelessWidget {
  final String text;
  const Label(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(text.toUpperCase(), style: mono(Pal.of(context).mute, size: 11)));
}

InputDecoration inputDeco(Pal p, String hint) {
  OutlineInputBorder b() => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.ink, width: 2.5));
  return InputDecoration(
      hintText: hint, hintStyle: TextStyle(color: p.mute), filled: true, fillColor: p.bg,
      isDense: true, contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      border: b(), enabledBorder: b(), focusedBorder: b());
}

Future<bool> confirm(BuildContext c, String msg, {String ok = 'Delete'}) async =>
    (await showDialog<bool>(
        context: c,
        builder: (ctx) => AlertDialog(content: Text(msg), actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ok)),
            ]))) ??
    false;

Color typeColor(Pal p, String type) =>
    type == 'income' ? p.green : type == 'investment' ? const Color(0xFF8B5CF6) : p.red;

/// A settings-style page with a back button and a scrolling list.
Widget subPage(BuildContext context, String title, List<Widget> children, {List<Widget>? actions}) {
  final p = Pal.of(context);
  return Scaffold(
    appBar: AppBar(
      title: Text(title, style: heavy(p.ink, 24)),
      leading: Padding(padding: const EdgeInsets.all(6), child: SqBtn('‹', () => Navigator.pop(context))),
      leadingWidth: 56,
      actions: actions,
    ),
    body: SafeArea(child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: children)),
  );
}
