import 'package:flutter_test/flutter_test.dart';
import 'package:stackd/migrations.dart';
import 'package:stackd/util.dart';

void main() {
  test('money groups digits by currency style', () {
    Fmt.symbol = '₹';
    Fmt.indian = true;
    expect(money(1234567), '₹12,34,567');
    expect(money(950), '₹950');
    Fmt.symbol = r'$';
    Fmt.indian = false;
    expect(money(1234567), r'$1,234,567');
    Fmt.symbol = '₹';
    Fmt.indian = true;
  });

  test('v1 data upgrades to v2 without losing anything', () {
    final v1 = {
      'entries': [
        {'id': 1, 'amt': 120, 'cat': 'food', 'sub': '', 'note': 'tea', 'date': '2026-01-02'},
        {'id': 2, 'amt': 5000, 'cat': 'c1', 'sub': '', 'note': '', 'date': '2026-01-03'},
      ],
      'cats': [
        {'id': 'c1', 'name': 'Movies', 'ic': '🎬', 'c': '#f4a8c7'}
      ],
      'budgets': {'food': 3000},
      'quick': [],
      'rules': [],
      'pin': '1234',
      'theme': 'dark',
    };
    final d = migrate(v1);
    expect(d['schema'], kSchema);
    final entries = d['entries'] as List;
    expect(entries.length, 2);
    expect((entries[0] as Map)['acc'], 'cash');
    expect((entries[0] as Map)['note'], 'tea');
    expect((d['cats'] as List).length, 6); // 5 built-in + 1 custom
    expect(d.containsKey('pin'), false);
    expect(d['pinHash'], isNotNull);
    expect(hashPin('1234', d['pinSalt'] as String), d['pinHash']);
    expect(d['budgets'], {'food': 3000});
    expect(d['theme'], 'dark');
    expect(d['onboarded'], true);
  });

  test('web-version backups (data key) are accepted', () {
    final d = migrate({'data': [{'id': 1, 'amt': 10, 'cat': 'food', 'date': '2026-01-01'}], 'cats': []});
    expect((d['entries'] as List).length, 1);
  });

  test('data from a newer version is refused, not overwritten', () {
    expect(() => migrate({'schema': 99}), throwsStateError);
  });
}
