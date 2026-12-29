import 'dart:io';
import 'package:local_auth/local_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'models.dart';
import 'store.dart';
import 'util.dart';

class Backup {
  static Future<Directory> dir() async {
    final d = Directory('${(await getApplicationDocumentsDirectory()).path}/backups');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  /// Saves one backup file per day (keeps the newest 7). Never throws.
  static Future<void> auto(AppStore s) async {
    try {
      if (s.safeMode || s.entries.isEmpty) return;
      final d = await dir();
      final f = File('${d.path}/stackd_${ymd(DateTime.now())}.json');
      if (!await f.exists()) await f.writeAsString(s.exportJson());
      final all = await list();
      for (final old in all.skip(7)) { await old.delete(); }
    } catch (_) {}
  }

  static Future<List<File>> list() async {
    final d = await dir();
    final files = d.listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  static Future<File> _tmp(String name, String content) async {
    final f = File('${(await getTemporaryDirectory()).path}/$name');
    await f.writeAsString(content);
    return f;
  }

  static Future<void> _share(File f) => Share.shareXFiles([XFile(f.path)]);

  static Future<void> shareBackup(AppStore s) async =>
      _share(await _tmp('stackd_backup_${ymd(DateTime.now())}.json', s.exportJson()));

  static String csv(AppStore s, List<Entry> l) {
    String q(String x) => '"${x.replaceAll('"', '""')}"';
    final b = StringBuffer('Date,Type,Category,Sub-type,Account,Note,Amount\n');
    for (final e in l) {
      final c = s.cat(e.cat);
      b.writeln([e.date, c.type, q(c.name), q(e.sub), q(s.acc(e.acc).name), q(e.note), e.amt].join(','));
    }
    return b.toString();
  }

  static Future<void> shareCsv(AppStore s) async {
    final l = List<Entry>.from(s.entries)..sort((a, b) => a.date.compareTo(b.date));
    await _share(await _tmp('stackd_entries_${ymd(DateTime.now())}.csv', csv(s, l)));
  }

  /// One-month PDF report. The built-in PDF font has no emoji or rupee glyph, so text is simplified.
  static Future<void> sharePdf(AppStore s) async {
    String clean(String x) => x.replaceAll(RegExp(r'[^\x00-\xFF]'), '').trim();
    String m(num n) => money(n).replaceAll('₹', 'Rs ').replaceAll('₩', 'KRW ');
    final items = s.monthEntries..sort((a, b) => a.date.compareTo(b.date));
    final byCat = <String, double>{};
    for (final e in items) { byCat[e.cat] = (byCat[e.cat] ?? 0) + e.amt; }
    pw.Widget cell(String t, {bool bold = false}) => pw.Padding(
        padding: const pw.EdgeInsets.all(4),
        child: pw.Text(t, style: pw.TextStyle(fontSize: 10, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal)));
    pw.Table table(List<List<String>> rows) => pw.Table(
        border: pw.TableBorder.all(width: .5),
        children: [for (var i = 0; i < rows.length; i++) pw.TableRow(children: [for (final c in rows[i]) cell(c, bold: i == 0)])]);
    final doc = pw.Document();
    doc.addPage(pw.MultiPage(build: (ctx) => [
          pw.Text('Stackd report - ${monthLabel(s.view)}', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 8),
          pw.Text('Income ${m(s.sumType(items, 'income'))}   Spent ${m(s.sumType(items, 'expense'))}   Invested ${m(s.sumType(items, 'investment'))}'),
          pw.SizedBox(height: 14),
          pw.Text('By category', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          table([
            ['Category', 'Type', 'Total'],
            for (final k in byCat.keys) [clean(s.cat(k).name), typeNames[s.cat(k).type] ?? '', m(byCat[k]!)],
          ]),
          pw.SizedBox(height: 14),
          pw.Text('All entries', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 4),
          table([
            ['Date', 'Category', 'Account', 'Note', 'Amount'],
            for (final e in items) [e.date, clean(s.cat(e.cat).name), clean(s.acc(e.acc).name), clean(e.note), m(e.amt)],
          ]),
        ]));
    await _share(await _tmpBytes('stackd_report_${ym(s.view)}.pdf', await doc.save()));
  }

  static Future<File> _tmpBytes(String name, List<int> bytes) async {
    final f = File('${(await getTemporaryDirectory()).path}/$name');
    await f.writeAsBytes(bytes);
    return f;
  }
}

class Bio {
  static final _a = LocalAuthentication();
  static Future<bool> available() async {
    try {
      return await _a.canCheckBiometrics && (await _a.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> auth() async {
    try {
      return await _a.authenticate(
          localizedReason: 'Unlock Stackd', options: const AuthenticationOptions(biometricOnly: true));
    } catch (_) {
      return false;
    }
  }
}
