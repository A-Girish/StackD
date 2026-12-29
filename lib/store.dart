import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'migrations.dart';
import 'models.dart';
import 'util.dart';

class AppStore extends ChangeNotifier {
  static const mainKey = 'stackd_v1'; // key kept from v1 so old data is found and upgraded in place

  SharedPreferences? _p;
  List<Entry> entries = [];
  List<Cat> cats = [];
  List<Account> accounts = defaultAccounts();
  List<Quick> quick = [];
  List<Rule> rules = [];
  List<Goal> goals = [];
  Map<String, double> budgets = {};
  String theme = 'system';
  String currency = '₹';
  String? pinHash, pinSalt;
  bool biometric = false, onboarded = false, locked = false;
  bool safeMode = false; // set when data could not be read: nothing is ever written
  String safeMsg = '';
  DateTime view = DateTime(DateTime.now().year, DateTime.now().month);

  // ---------- load / save ----------
  Future<void> init() async {
    _p = await SharedPreferences.getInstance();
    final raw = _p!.getString(mainKey);
    if (raw != null) {
      try {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        final v = ((j['schema'] ?? 1) as num).toInt();
        if (v > kSchema) {
          safeMode = true;
          safeMsg = 'Your data was saved by a newer version of Stackd. Update the app to open it. Nothing was changed.';
        } else {
          Map<String, dynamic> d = j;
          if (v < kSchema) {
            await _p!.setString('stackd_pre_v$v', raw); // safety copy before upgrading
            d = migrate(j);
          }
          _load(d, prefs: true);
          if (v < kSchema) await _p!.setString(mainKey, jsonEncode(toJson()));
        }
      } catch (e) {
        safeMode = true;
        safeMsg = 'Stackd could not read your saved data, so it was left untouched. Update the app or restore a backup.';
      }
    }
    _applyCurrency();
    locked = pinHash != null && !safeMode;
    genRec();
  }

  void _load(Map<String, dynamic> d, {required bool prefs}) {
    List<Map<String, dynamic>> l(dynamic v) => ((v ?? []) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    entries = l(d['entries']).map(Entry.fromJson).toList();
    cats = l(d['cats']).map(Cat.fromJson).toList();
    accounts = l(d['accounts']).map(Account.fromJson).toList();
    if (accounts.isEmpty) accounts = defaultAccounts();
    quick = l(d['quick']).map(Quick.fromJson).toList();
    rules = l(d['rules']).map(Rule.fromJson).toList();
    goals = l(d['goals']).map(Goal.fromJson).toList();
    budgets = ((d['budgets'] ?? {}) as Map).map((k, v) => MapEntry(k.toString(), (v as num).toDouble()));
    currency = (d['currency'] ?? currency) as String;
    if (prefs) {
      theme = (d['theme'] ?? 'system') as String;
      pinHash = d['pinHash'] as String?;
      pinSalt = d['pinSalt'] as String?;
      biometric = (d['biometric'] ?? false) as bool;
      onboarded = (d['onboarded'] ?? false) as bool;
    } else {
      onboarded = true;
    }
  }

  Map<String, dynamic> toJson({bool prefs = true}) => {
        'schema': kSchema,
        'entries': entries.map((e) => e.toJson()).toList(),
        'cats': cats.map((c) => c.toJson()).toList(),
        'accounts': accounts.map((a) => a.toJson()).toList(),
        'quick': quick.map((q) => q.toJson()).toList(),
        'rules': rules.map((r) => r.toJson()).toList(),
        'goals': goals.map((g) => g.toJson()).toList(),
        'budgets': budgets,
        'currency': currency,
        if (prefs) ...{
          'theme': theme,
          'biometric': biometric,
          'onboarded': onboarded,
          if (pinHash != null) 'pinHash': pinHash,
          if (pinSalt != null) 'pinSalt': pinSalt,
        },
      };

  void save() {
    if (!safeMode) _p?.setString(mainKey, jsonEncode(toJson()));
    notifyListeners();
  }

  void _applyCurrency() {
    Fmt.symbol = currency;
    Fmt.indian = currency == '₹';
  }

  // ---------- derived ----------
  List<Cat> get visibleCats => cats.where((c) => !c.hidden).toList();
  Cat cat(String id) => id == transferId
      ? Cat(transferId, 'Transfer', '🔁', '#cdc6b3', type: 'transfer')
      : cats.firstWhere((c) => c.id == id, orElse: () => Cat('other', 'Other', '🏷️', '#dddddd'));
  Account acc(String id) => accounts.firstWhere((a) => a.id == id, orElse: () => Account(id, id, '💳'));
  List<Entry> get monthEntries => entries.where((e) => e.date.startsWith(ym(view))).toList();
  Entry? get lastEntry => entries.isEmpty ? null : entries.reduce((a, b) => a.id >= b.id ? a : b);
  double sumType(Iterable<Entry> l, String type) =>
      l.where((e) => cat(e.cat).type == type).fold<double>(0, (a, e) => a + e.amt);

  // ---------- navigation state ----------
  void prevMonth() { view = DateTime(view.year, view.month - 1); notifyListeners(); }
  void nextMonth() { view = DateTime(view.year, view.month + 1); notifyListeners(); }

  // ---------- entries ----------
  int newId() => DateTime.now().microsecondsSinceEpoch;
  void addEntry(Entry e) { entries.add(e); _showMonthOf(e.date); save(); }
  void updateEntry(Entry e) {
    final i = entries.indexWhere((x) => x.id == e.id);
    if (i >= 0) entries[i] = e;
    _showMonthOf(e.date);
    save();
  }
  Entry? deleteEntry(int id) {
    final i = entries.indexWhere((e) => e.id == id);
    if (i < 0) return null;
    final e = entries.removeAt(i);
    save();
    return e;
  }
  void restoreEntry(Entry e) { entries.add(e); save(); }
  void _showMonthOf(String date) { final d = DateTime.parse(date); view = DateTime(d.year, d.month); }

  // ---------- categories ----------
  String newCatId() => 'c${DateTime.now().microsecondsSinceEpoch}';
  bool catNameTaken(String n, {String? except}) =>
      cats.any((c) => c.id != except && c.name.toLowerCase() == n.trim().toLowerCase());
  void addCat(Cat c) { cats.add(c); save(); }
  void updateCat(Cat c) {
    final i = cats.indexWhere((x) => x.id == c.id);
    if (i >= 0) cats[i] = c;
    save();
  }
  int catUsage(String id) => entries.where((e) => e.cat == id).length + rules.where((r) => r.cat == id).length;
  bool deleteCat(String id) {
    if (catUsage(id) > 0) return false;
    cats.removeWhere((c) => c.id == id);
    budgets.remove(id);
    save();
    return true;
  }
  void reorderCats(int o, int n) {
    if (n > o) n--;
    cats.insert(n, cats.removeAt(o));
    save();
  }

  // ---------- accounts ----------
  void addAccount(String name, String icon) { accounts.add(Account('a${newId()}', name.trim(), icon)); save(); }
  bool deleteAccount(String id) {
    if (accounts.length <= 1 || entries.any((e) => e.acc == id || e.to == id)) return false;
    accounts.removeWhere((a) => a.id == id);
    save();
    return true;
  }

  // ---------- budgets, quick add, recurring ----------
  void setBudget(String id, double? v) {
    if (v != null && v > 0) { budgets[id] = v; } else { budgets.remove(id); }
    save();
  }
  void addQuick(Quick q) { quick.add(q); if (quick.length > 6) quick = quick.sublist(quick.length - 6); save(); }
  void addRule(Rule r) { rules.add(r); save(); }
  void removeRule(int i) { rules.removeAt(i); save(); }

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

  // ---------- goals ----------
  String newGoalId() => 'g${DateTime.now().microsecondsSinceEpoch}';
  void addGoal(Goal g) { goals.add(g); save(); }
  void updateGoal(Goal g) {
    final i = goals.indexWhere((x) => x.id == g.id);
    if (i >= 0) goals[i] = g;
    save();
  }
  void deleteGoal(String id) { goals.removeWhere((g) => g.id == id); save(); }

  // ---------- accounts and budgets ----------
  /// Money in minus money out for one account: income and incoming transfers, less spending,
  /// investments and outgoing transfers.
  double accountNet(String id) {
    var n = 0.0;
    for (final e in entries) {
      if (e.cat == transferId) {
        if (e.acc == id) n -= e.amt;
        if (e.to == id) n += e.amt;
      } else if (e.acc == id) {
        n += cat(e.cat).type == 'income' ? e.amt : -e.amt;
      }
    }
    return n;
  }

  /// Share of a category's monthly budget used (0 when there is no budget). month = 'yyyy-MM'.
  double budgetPct(String catId, String month) {
    final b = budgets[catId];
    if (b == null || b <= 0) return 0;
    final spent = entries.where((e) => e.cat == catId && e.date.startsWith(month)).fold<double>(0, (a, e) => a + e.amt);
    return spent / b;
  }

  // ---------- settings ----------
  void setTheme(String t) { theme = t; save(); }
  void setCurrency(String c) { currency = c; _applyCurrency(); save(); }
  void setBiometric(bool b) { biometric = b; save(); }
  void completeOnboarding(String pack, String symbol) {
    cats = starterPacks()[pack] ?? [];
    currency = symbol;
    _applyCurrency();
    onboarded = true;
    save();
  }
  void setPin(String? pin) {
    if (pin == null) {
      pinHash = null; pinSalt = null; biometric = false;
    } else {
      pinSalt = DateTime.now().microsecondsSinceEpoch.toString();
      pinHash = hashPin(pin, pinSalt!);
    }
    save();
  }
  bool unlock(String pin) {
    if (pinHash != null && hashPin(pin, pinSalt ?? '') == pinHash) { locked = false; notifyListeners(); return true; }
    return false;
  }
  void unlockWithBiometric() { locked = false; notifyListeners(); }

  // ---------- backup ----------
  String exportJson() => const JsonEncoder.withIndent(' ').convert(toJson(prefs: false));

  /// Restores a backup (this version or older, including web-version backups).
  /// A safety copy of the current data is kept in 'stackd_pre_import'.
  bool importJson(String text) {
    try {
      final j = jsonDecode(text) as Map<String, dynamic>;
      if (j['entries'] is! List && j['data'] is! List) return false;
      final d = migrate(j);
      _p?.setString('stackd_pre_import', jsonEncode(toJson()));
      _load(d, prefs: false);
      _applyCurrency();
      save();
      return true;
    } catch (_) {
      return false;
    }
  }
}
