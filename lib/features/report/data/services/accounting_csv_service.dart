import 'package:intl/intl.dart';
import 'package:tokona/features/report/domain/models/accounting_journal_models.dart';

class AccountingCsvService {
  AccountingCsvService._();

  static const String sampleTemplate =
      'Tanggal,No Bukti,Kode Akun,Nama Akun,Keterangan,Debit,Kredit\n'
      '2026-12-30,JRN-001,6-100,Beban Operasional,Listrik Toko,150000,0\n'
      '2026-12-30,JRN-001,1-100,Kas & Bank,Listrik Toko,0,150000';

  static String exportJournalCsv(List<JournalEntry> entries) {
    final df = DateFormat('yyyy-MM-dd HH:mm');
    final buf = StringBuffer('Tanggal,No Bukti,Kode Akun,Nama Akun,Keterangan,Debit,Kredit\n');
    for (final e in entries.reversed) {
      final desc = e.description.replaceAll(',', ' ');
      for (final l in e.lines) {
        buf.writeln(
          '${df.format(e.date)},${e.refNo},${l.accountCode},${l.accountName.replaceAll(',', ' ')},$desc,${l.debit.toStringAsFixed(0)},${l.credit.toStringAsFixed(0)}',
        );
      }
    }
    return buf.toString();
  }

  static String exportTrialBalanceCsv(List<TrialBalanceRow> rows) {
    final buf = StringBuffer('Kode Akun,Nama Akun,Kategori,Total Debit,Total Kredit\n');
    for (final r in rows) {
      buf.writeln(
        '${r.accountCode},${r.accountName.replaceAll(',', ' ')},${r.category},${r.debitTotal.toStringAsFixed(0)},${r.creditTotal.toStringAsFixed(0)}',
      );
    }
    return buf.toString();
  }

  static ({List<JournalEntry> entries, String? error}) parseJournalCsv(String raw) {
    final lines = raw.split(RegExp(r'\r?\n')).map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    if (lines.isEmpty) return (entries: [], error: 'Teks CSV kosong.');

    final startIdx = lines.first.toLowerCase().contains('kode akun') ? 1 : 0;
    final grouped = <String, List<({DateTime dt, String ref, String desc, JournalLine line})>>{};

    for (int i = startIdx; i < lines.length; i++) {
      final cols = lines[i].split(',').map((c) => c.trim()).toList();
      if (cols.length < 7) {
        return (entries: [], error: 'Baris ${i + 1} kurang dari 7 kolom (Tanggal,No Bukti,Kode Akun,Nama Akun,Keterangan,Debit,Kredit).');
      }
      final dt = DateTime.tryParse(cols[0]) ?? DateTime.now();
      final ref = cols[1].isNotEmpty ? cols[1] : 'JRN-${i + 1}';
      final code = cols[2];
      final name = cols[3].isNotEmpty ? cols[3] : ChartOfAccount.lookup(code).name;
      final desc = cols[4].isNotEmpty ? cols[4] : 'Jurnal Impor';
      final debit = double.tryParse(cols[5].replaceAll('.', '').replaceAll('Rp', '').trim()) ?? 0;
      final credit = double.tryParse(cols[6].replaceAll('.', '').replaceAll('Rp', '').trim()) ?? 0;
      if (debit == 0 && credit == 0) continue;
      grouped.putIfAbsent('$ref|${cols[0]}', () => []).add((
        dt: dt,
        ref: ref,
        desc: desc,
        line: JournalLine(accountCode: code, accountName: name, debit: debit, credit: credit),
      ));
    }

    if (grouped.isEmpty) return (entries: [], error: 'Tidak ada baris jurnal valid.');

    final entries = <JournalEntry>[];
    for (final g in grouped.entries) {
      final list = g.value;
      final entry = JournalEntry(
        id: 'csv-${g.key}',
        date: list.first.dt,
        refNo: list.first.ref,
        description: list.first.desc,
        source: 'IMPORT',
        lines: list.map((e) => e.line).toList(),
      );
      if (!entry.isBalanced) {
        return (
          entries: [],
          error: 'No Bukti ${entry.refNo} tidak seimbang (Debit ${entry.totalDebit.toStringAsFixed(0)} ≠ Kredit ${entry.totalCredit.toStringAsFixed(0)}).',
        );
      }
      entries.add(entry);
    }
    return (entries: entries, error: null);
  }
}
