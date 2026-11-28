import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';
import 'util.dart';

class AppStore extends ChangeNotifier {
  static const base = [
    Cat('food', 'Food', '🍔', '#f6b73c'),
    Cat('travel', 'Travel', '🚌', '#7cc4f2'),
    Cat('essentials', 'Essentials', '🛒', '#8fd3a8'),
    Cat('bills', 'Bills', '🧾', '#f19a90'),
    Cat('investments', 'Investments', '📈', '#b9a4f0'),
  ];
  static const extraColors = ['#f4a8c7', '#a8e0e8', '#d6e08a', '#f2c28b', '#c3b5f7'];
  static const billSubs = ['Recharge', 'Room rent', 'Electricity', 'Water', 'Internet', 'Other'];
  static const invSubs = ['SIP', 'Stocks', 'FD', 'Gold', 'Other'];
  static const emojis = ['🎬', '🎮', '🎓', '💊', '🏠', '🐶', '🎁', '☕', '👕', '💇', '📱', '✈️', '🍕', '🏋️', '💸', '🛠️'];
  static List<String> subsFor(String c) => c == 'bills' ? billSubs : c == 'investments' ? invSubs : const [];

  SharedPreferences? _p;
  List<Entry> entries = [];
  List<Cat> custom = [];
  List<Quick> quick = [];
  List<Rule> rules = [];
  Map<String, double> budgets = {};
  String theme = 'system'; // system | light | dark
  String? pin;
  bool locked = false;
  DateTime view = DateTime(DateTime.now().year, DateTime.now().month);
  String? filter;
  String query = '';
  String sort = 'new'; // new | old | high

  List<Cat> get cats => [...base, ...custom];
  Cat cat(String id) => cats.firstWhere((c) => c.id == id,
      orElse: () => const Cat('other', 'Other', '🏷️', '#dddddd'));
  List<Entry> get monthEntries => entries.where((e) => e.date.startsWith(ym(view))).toList();

  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    final raw = _p!.getString('stackd_v1');
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        _load(j);
        theme = (j['theme'] ?? 'system') as String;
        pin = j['pin'] as String?;
      } catch (_) {}
    }
    locked = pin != null;
    genRec();
  }

  void _load(Map<String, dynamic> j) {
    List<Map<String, dynamic>> L(dynamic v) =>
        ((v ?? []) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    entries = L(j['entries'] ?? j['data']).map(Entry.fromJson).toList();
    custom = L(j['cats']).map(Cat.fromJson).toList();
    quick = L(j['quick']).map(Quick.fromJson).toList();
    rules = L(j['rules']).map(Rule.fromJson).toList();
    budgets = ((j['budgets'] ?? {}) as Map).map((k, v) => MapEntry(k.toString(), (v as num).toDouble()));
  }

  Map<String, dynamic> toJson({bool prefs = true}) => {
        'entries': entries.map((e) => e.toJson()).toList(),
        'cats': custom.map((c) => c.toJson()).toList(),
        'quick': quick.map((q) => q.toJson()).toList(),
        'rules': rules.map((r) => r.toJson()).toList(),
        'budgets': budgets,
        if (prefs) 'theme': theme,
        if (prefs && pin != null) 'pin': pin,
      };

  void save() {
    _p?.setString('stackd_v1', jsonEncode(toJson()));
    notifyListeners();
  }

  // ----- month / filters
  void prevMonth() { view = DateTime(view.year, view.month - 1); notifyListeners(); }
  void nextMonth() { view = DateTime(view.year, view.month + 1); notifyListeners(); }
  void setFilter(String? f) { filter = filter == f ? null : f; notifyListeners(); }
  void setQuery(String q) { query = q; notifyListeners(); }
  void setSort(String s) { sort = s; notifyListeners(); }

  // ----- entries
  void _showMonthOf(String date) { final d = DateTime.parse(date); view = DateTime(d.year, d.month); }
  void addEntry(Entry e) { entries.add(e); _showMonthOf(e.date); save(); }
  void updateEntry(Entry e) {
    final i = entries.indexWhere((x) => x.id == e.id);
    if (i >= 0) entries[i] = e;
    _showMonthOf(e.date);
    save();
  }
  void deleteEntry(int id) { entries.removeWhere((e) => e.id == id); save(); }
  int newId() => DateTime.now().microsecondsSinceEpoch;

  // ----- categories
  String? addCat(String name, String icon) {
    final n = name.trim();
    if (n.isEmpty) return 'Enter a category name.';
    if (cats.any((c) => c.name.toLowerCase() == n.toLowerCase())) return 'That category already exists.';
    custom.add(Cat('c${newId()}', n, icon, extraColors[custom.length % extraColors.length]));
    save();
    return null;
  }
  bool deleteCat(String id) {
    if (entries.any((e) => e.cat == id)) return false;
    custom.removeWhere((c) => c.id == id);
    budgets.remove(id);
    if (filter == id) filter = null;
    save();
    return true;
  }

  // ----- budgets, quick add, recurring
  void setBudget(String id, double? v) {
    if (v != null && v > 0) { budgets[id] = v; } else { budgets.remove(id); }
    save();
  }
  void addQuick(Quick q) { quick.add(q); if (quick.length > 6) quick = quick.sublist(quick.length - 6); save(); }
  void addRule(Rule r) { rules.add(r); save(); }
  void removeRule(int i) { rules.removeAt(i); save(); }

  /// Posts this month's recurring bills once their day arrives.
  void genRec() {
    final n = DateTime.now();
    final k = ym(n);
    var changed = false;
    for (final r in rules) {
      if (r.last != k && n.day >= r.day) {
        entries.add(Entry(id: newId() + entries.length, amt: r.amt, cat: r.cat, note: r.name,
            date: '$k-${r.day.toString().padLeft(2, '0')}'));
        r.last = k;
        changed = true;
      }
    }
    if (changed) save();
  }

  // ----- settings
  void setTheme(String t) { theme = t; save(); }
  void setPin(String? p) { pin = p; save(); }
  bool unlock(String p) {
    if (p == pin) { locked = false; notifyListeners(); return true; }
    return false;
  }

  String exportJson() => const JsonEncoder.withIndent(' ').convert(toJson(prefs: false));
  bool importJson(String text) {
    try {
      final j = jsonDecode(text) as Map<String, dynamic>;
      if (j['entries'] is! List && j['data'] is! List) return false;
      _load(j);
      save();
      return true;
    } catch (_) {
      return false;
    }
  }
}
