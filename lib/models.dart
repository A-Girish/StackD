import 'package:flutter/material.dart';

Color hexColor(String h) => Color(int.parse('FF${h.replaceAll('#', '')}', radix: 16));

const catTypes = ['expense', 'investment', 'income'];
const typeNames = {'expense': 'Spend', 'investment': 'Invest', 'income': 'Income'};
const palette = ['#f6b73c', '#7cc4f2', '#8fd3a8', '#f19a90', '#b9a4f0', '#f4a8c7', '#a8e0e8', '#d6e08a', '#f2c28b', '#c3b5f7', '#e8d27a', '#9ad1c0'];

class Cat {
  final String id;
  String name, icon, hex, type;
  List<String> subs;
  bool hidden, pinned;
  Cat(this.id, this.name, this.icon, this.hex, {this.type = 'expense', List<String>? subs, this.hidden = false, this.pinned = false})
      : subs = subs ?? [];
  Color get color => hexColor(hex);
  Cat copy() => Cat(id, name, icon, hex, type: type, subs: List.of(subs), hidden: hidden, pinned: pinned);
  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'ic': icon, 'c': hex, 'type': type, 'subs': subs, 'hidden': hidden, 'pinned': pinned};
  factory Cat.fromJson(Map<String, dynamic> j) => Cat(
        j['id'] as String, j['name'] as String, (j['ic'] ?? '🏷️') as String, (j['c'] ?? '#dddddd') as String,
        type: (j['type'] ?? 'expense') as String,
        subs: ((j['subs'] ?? []) as List).map((e) => e.toString()).toList(),
        hidden: (j['hidden'] ?? false) as bool,
        pinned: (j['pinned'] ?? false) as bool,
      );
}

class Account {
  final String id;
  String name, icon;
  Account(this.id, this.name, this.icon);
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'ic': icon};
  factory Account.fromJson(Map<String, dynamic> j) => Account(j['id'] as String, j['name'] as String, (j['ic'] ?? '💳') as String);
}

List<Account> defaultAccounts() => [Account('cash', 'Cash', '💵'), Account('upi', 'UPI', '📲'), Account('bank', 'Bank', '🏦')];

class Entry {
  final int id;
  double amt;
  String cat, sub, note, date, acc, to; // date = yyyy-MM-dd; 'to' = destination account of a transfer
  Entry({required this.id, required this.amt, required this.cat, this.sub = '', this.note = '', required this.date, this.acc = 'cash', this.to = ''});
  Map<String, dynamic> toJson() => {'id': id, 'amt': amt, 'cat': cat, 'sub': sub, 'note': note, 'date': date, 'acc': acc, 'to': to};
  factory Entry.fromJson(Map<String, dynamic> j) => Entry(
        id: (j['id'] as num).toInt(),
        amt: (j['amt'] as num).toDouble(),
        cat: j['cat'] as String,
        sub: (j['sub'] ?? '') as String,
        note: (j['note'] ?? '') as String,
        date: j['date'] as String,
        acc: (j['acc'] ?? 'cash') as String,
        to: (j['to'] ?? '') as String,
      );
}

class Quick {
  final double amt;
  final String cat, sub, note;
  const Quick(this.amt, this.cat, this.sub, this.note);
  Map<String, dynamic> toJson() => {'amt': amt, 'cat': cat, 'sub': sub, 'note': note};
  factory Quick.fromJson(Map<String, dynamic> j) => Quick((j['amt'] as num).toDouble(), j['cat'] as String,
      (j['sub'] ?? '') as String, (j['note'] ?? '') as String);
}

class Rule {
  final double amt;
  final String cat, name;
  final int day;
  String last;
  Rule(this.amt, this.cat, this.name, this.day, [this.last = '']);
  Map<String, dynamic> toJson() => {'amt': amt, 'cat': cat, 'name': name, 'day': day, 'last': last};
  factory Rule.fromJson(Map<String, dynamic> j) => Rule((j['amt'] as num).toDouble(), j['cat'] as String,
      j['name'] as String, (j['day'] as num).toInt(), (j['last'] ?? '') as String);
}

// ---- default and starter categories ----
const _bill = ['Recharge', 'Room rent', 'Electricity', 'Water', 'Internet', 'Other'];
const _inv = ['SIP', 'Stocks', 'FD', 'Gold', 'Other'];

/// The five categories every pre-2.0 user already has.
List<Cat> defaultCats() => [
      Cat('food', 'Food', '🍔', '#f6b73c'),
      Cat('travel', 'Travel', '🚌', '#7cc4f2'),
      Cat('essentials', 'Essentials', '🛒', '#8fd3a8'),
      Cat('bills', 'Bills', '🧾', '#f19a90', subs: _bill),
      Cat('investments', 'Investments', '📈', '#b9a4f0', type: 'investment', subs: _inv),
    ];

Map<String, List<Cat>> starterPacks() => {
      'Student': [
        Cat('food', 'Food', '🍔', '#f6b73c'),
        Cat('travel', 'Travel', '🚌', '#7cc4f2'),
        Cat('books', 'Books', '📚', '#8fd3a8'),
        Cat('fees', 'Fees', '🎓', '#f19a90'),
        Cat('fun', 'Fun', '🎮', '#f4a8c7'),
        Cat('savings', 'Savings', '🐷', '#b9a4f0', type: 'investment'),
        Cat('pocket', 'Pocket money', '💰', '#9ad1c0', type: 'income'),
      ],
      'Working professional': [
        Cat('food', 'Food', '🍔', '#f6b73c'),
        Cat('travel', 'Travel', '🚌', '#7cc4f2'),
        Cat('rent', 'Rent', '🏠', '#f2c28b'),
        Cat('bills', 'Bills', '🧾', '#f19a90', subs: _bill),
        Cat('shopping', 'Shopping', '🛍️', '#f4a8c7'),
        Cat('investments', 'Investments', '📈', '#b9a4f0', type: 'investment', subs: _inv),
        Cat('salary', 'Salary', '💼', '#8fd3a8', type: 'income'),
      ],
      'Family': [
        Cat('groceries', 'Groceries', '🛒', '#8fd3a8'),
        Cat('kids', 'Kids', '🧒', '#f4a8c7'),
        Cat('school', 'School', '🎒', '#7cc4f2'),
        Cat('health', 'Health', '💊', '#f19a90'),
        Cat('bills', 'Bills', '🧾', '#f6b73c', subs: _bill),
        Cat('travel', 'Travel', '🚗', '#a8e0e8'),
        Cat('investments', 'Investments', '📈', '#b9a4f0', type: 'investment', subs: _inv),
        Cat('salary', 'Salary', '💼', '#d6e08a', type: 'income'),
      ],
      'Freelancer': [
        Cat('food', 'Food', '🍔', '#f6b73c'),
        Cat('travel', 'Travel', '🚌', '#7cc4f2'),
        Cat('software', 'Software', '💻', '#a8e0e8'),
        Cat('equipment', 'Equipment', '🛠️', '#f2c28b'),
        Cat('tax', 'Taxes', '🧮', '#f19a90'),
        Cat('investments', 'Investments', '📈', '#b9a4f0', type: 'investment', subs: _inv),
        Cat('clients', 'Client payments', '💸', '#8fd3a8', type: 'income'),
      ],
      'Start empty': [],
    };

/// Reserved category id for moving money between your own accounts. Never counted as spending.
const transferId = '_transfer';

class Goal {
  final String id;
  String name, icon, due; // due = yyyy-MM-dd or ''
  double target, saved;
  Goal(this.id, this.name, this.icon, this.target, {this.saved = 0, this.due = ''});
  double get pct => target <= 0 ? 0 : (saved / target).clamp(0.0, 1.0);
  bool get done => target > 0 && saved >= target;
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'ic': icon, 'target': target, 'saved': saved, 'due': due};
  factory Goal.fromJson(Map<String, dynamic> j) => Goal(j['id'] as String, j['name'] as String, (j['ic'] ?? '🎯') as String,
      (j['target'] as num).toDouble(),
      saved: ((j['saved'] ?? 0) as num).toDouble(), due: (j['due'] ?? '') as String);
}
