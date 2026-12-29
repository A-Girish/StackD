import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'models.dart';

/// Current storage format. Bump this and add a step to [_steps] whenever the saved data changes shape.
const kSchema = 2;

String hashPin(String pin, String salt) => sha256.convert(utf8.encode('$salt:$pin')).toString();

/// Upgrades saved data (or an imported backup) step by step to [kSchema].
/// Never deletes user data. Throws if the data is newer than this app understands.
Map<String, dynamic> migrate(Map<String, dynamic> input) {
  var v = ((input['schema'] ?? 1) as num).toInt();
  if (v > kSchema) throw StateError('Data is from a newer version of Stackd');
  var d = Map<String, dynamic>.from(input);
  while (v < kSchema) {
    final step = _steps[v];
    if (step == null) throw StateError('No migration from v$v');
    d = step(d);
    v++;
    d['schema'] = v;
  }
  return d;
}

final Map<int, Map<String, dynamic> Function(Map<String, dynamic>)> _steps = {1: _v1to2};

List<Map<String, dynamic>> _list(dynamic v) =>
    ((v ?? []) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

/// v1 -> v2: categories become fully editable and typed, entries get an account,
/// the PIN is stored as a salted hash, and accounts/currency settings appear.
Map<String, dynamic> _v1to2(Map<String, dynamic> j) {
  final old = _list(j['cats']); // v1 stored only custom categories
  final custom = old.map((c) => {...c, 'type': c['type'] ?? 'expense', 'subs': c['subs'] ?? [], 'hidden': false}).toList();
  final entries = _list(j['entries'] ?? j['data']).map((e) => {...e, 'acc': e['acc'] ?? 'cash'}).toList();
  final out = <String, dynamic>{
    ...j,
    'entries': entries,
    'cats': [...defaultCats().map((c) => c.toJson()), ...custom],
    'accounts': j['accounts'] ?? defaultAccounts().map((a) => a.toJson()).toList(),
    'currency': j['currency'] ?? '₹',
    'onboarded': true, // existing users skip the welcome screens
  };
  out.remove('data');
  final pin = j['pin'];
  if (pin is String && pin.isNotEmpty) {
    final salt = DateTime.now().microsecondsSinceEpoch.toString();
    out['pinSalt'] = salt;
    out['pinHash'] = hashPin(pin, salt);
  }
  out.remove('pin');
  return out;
}
