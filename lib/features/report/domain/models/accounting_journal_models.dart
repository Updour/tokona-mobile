class ChartOfAccount {
  final String code;
  final String name;
  final String category;
  final String normalBalance;

  const ChartOfAccount({
    required this.code,
    required this.name,
    required this.category,
    required this.normalBalance,
  });

  static const List<ChartOfAccount> defaultAccounts = [
    ChartOfAccount(code: '1-100', name: 'Kas & Bank', category: 'Aset', normalBalance: 'Debit'),
    ChartOfAccount(code: '1-200', name: 'Piutang Kasbon', category: 'Aset', normalBalance: 'Debit'),
    ChartOfAccount(code: '1-300', name: 'Persediaan Stok', category: 'Aset', normalBalance: 'Debit'),
    ChartOfAccount(code: '1-400', name: 'Piutang Refund Supplier', category: 'Aset', normalBalance: 'Debit'),
    ChartOfAccount(code: '2-100', name: 'Hutang PPN Keluaran', category: 'Kewajiban', normalBalance: 'Kredit'),
    ChartOfAccount(code: '2-200', name: 'Hutang PayLater / Dagang', category: 'Kewajiban', normalBalance: 'Kredit'),
    ChartOfAccount(code: '3-100', name: 'Modal Disetor', category: 'Modal', normalBalance: 'Kredit'),
    ChartOfAccount(code: '3-200', name: 'Prive Pemilik', category: 'Modal', normalBalance: 'Debit'),
    ChartOfAccount(code: '3-300', name: 'Laba Ditahan', category: 'Modal', normalBalance: 'Kredit'),
    ChartOfAccount(code: '4-100', name: 'Penjualan', category: 'Pendapatan', normalBalance: 'Kredit'),
    ChartOfAccount(code: '4-200', name: 'Diskon Penjualan', category: 'Pendapatan', normalBalance: 'Debit'),
    ChartOfAccount(code: '4-250', name: 'Pembulatan Penjualan', category: 'Pendapatan', normalBalance: 'Kredit'),
    ChartOfAccount(code: '4-300', name: 'Laba CO Order', category: 'Pendapatan', normalBalance: 'Kredit'),
    ChartOfAccount(code: '4-350', name: 'Retur & Potongan Pembelian', category: 'Pendapatan', normalBalance: 'Kredit'),
    ChartOfAccount(code: '5-100', name: 'Harga Pokok Penjualan', category: 'HPP', normalBalance: 'Debit'),
    ChartOfAccount(code: '6-100', name: 'Beban Operasional', category: 'Beban', normalBalance: 'Debit'),
  ];

  static ChartOfAccount lookup(String code) {
    for (final a in defaultAccounts) {
      if (a.code == code) return a;
    }
    return ChartOfAccount(code: code, name: 'Akun $code', category: 'Lainnya', normalBalance: 'Debit');
  }
}

class JournalLine {
  final String accountCode;
  final String accountName;
  final double debit;
  final double credit;

  const JournalLine({
    required this.accountCode,
    required this.accountName,
    this.debit = 0,
    this.credit = 0,
  });
}

class JournalEntry {
  final String id;
  final DateTime date;
  final String refNo;
  final String description;
  final String source;
  final List<JournalLine> lines;

  const JournalEntry({
    required this.id,
    required this.date,
    required this.refNo,
    required this.description,
    required this.source,
    required this.lines,
  });

  double get totalDebit => lines.fold(0.0, (s, l) => s + l.debit);
  double get totalCredit => lines.fold(0.0, (s, l) => s + l.credit);
  bool get isBalanced => (totalDebit - totalCredit).abs() < 0.5;
}

class TrialBalanceRow {
  final String accountCode;
  final String accountName;
  final String category;
  final double debitTotal;
  final double creditTotal;

  const TrialBalanceRow({
    required this.accountCode,
    required this.accountName,
    required this.category,
    required this.debitTotal,
    required this.creditTotal,
  });
}

class AccountingPeriodLock {
  final String id;
  final String storeId;
  final String periodKey;
  final DateTime lockedAt;
  final double netProfit;
  final double totalAssets;
  final double totalDebit;
  final double totalCredit;

  const AccountingPeriodLock({
    required this.id,
    required this.storeId,
    required this.periodKey,
    required this.lockedAt,
    required this.netProfit,
    required this.totalAssets,
    required this.totalDebit,
    required this.totalCredit,
  });
}
