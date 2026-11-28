import 'package:material_ui/material_ui.dart';

Color hexColor(String h) => Color(int.parse('FF${h.replaceAll('#', '')}', radix: 16));

class Cat {
  final String id, name, icon, hex;
  const Cat(this.id, this.name, this.icon, this.hex);
  Color get color => hexColor(hex);
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'ic': icon, 'c': hex};
  factory Cat.fromJson(Map<String, dynamic> j) =>
      Cat(j['id'] as String, j['name'] as String, j['ic'] as String, j['c'] as String);
}

class Entry {
  final int id;
  double amt;
  String cat, sub, note, date; // date = yyyy-MM-dd
  Entry({required this.id, required this.amt, required this.cat, this.sub = '', this.note = '', required this.date});
  Map<String, dynamic> toJson() => {'id': id, 'amt': amt, 'cat': cat, 'sub': sub, 'note': note, 'date': date};
  factory Entry.fromJson(Map<String, dynamic> j) => Entry(
        id: (j['id'] as num).toInt(),
        amt: (j['amt'] as num).toDouble(),
        cat: j['cat'] as String,
        sub: (j['sub'] ?? '') as String,
        note: (j['note'] ?? '') as String,
        date: j['date'] as String,
      );
}

class Quick {
  final double amt;
  final String cat, sub, note;
  const Quick(this.amt, this.cat, this.sub, this.note);
  Map<String, dynamic> toJson() => {'amt': amt, 'cat': cat, 'sub': sub, 'note': note};
  factory Quick.fromJson(Map<String, dynamic> j) => Quick((j['amt'] as num).toDouble(),
      j['cat'] as String, (j['sub'] ?? '') as String, (j['note'] ?? '') as String);
}

class Rule {
  final double amt;
  final String cat, name;
  final int day;
  String last; // month (yyyy-MM) it last posted
  Rule(this.amt, this.cat, this.name, this.day, [this.last = '']);
  Map<String, dynamic> toJson() => {'amt': amt, 'cat': cat, 'name': name, 'day': day, 'last': last};
  factory Rule.fromJson(Map<String, dynamic> j) => Rule((j['amt'] as num).toDouble(), j['cat'] as String,
      j['name'] as String, (j['day'] as num).toInt(), (j['last'] ?? '') as String);
}
