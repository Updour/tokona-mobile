class ProfitLossData {
  final double grossSales;
  final double discountTotal;
  final double voidTotal;
  final double netSales;
  final double cogs;
  final double coOrderProfit;
  final double operatingExpenses;

  const ProfitLossData({
    required this.grossSales,
    required this.discountTotal,
    required this.voidTotal,
    required this.netSales,
    required this.cogs,
    required this.coOrderProfit,
    required this.operatingExpenses,
  });

  double get roundingTotal => netSales - (grossSales - discountTotal);
  double get grossProfit => netSales - cogs;
  double get netProfit => grossProfit + coOrderProfit - operatingExpenses;
  double get grossMarginPct => netSales > 0 ? (grossProfit / netSales) * 100 : 0.0;
  double get netMarginPct => netSales > 0 ? (netProfit / netSales) * 100 : 0.0;

  static const empty = ProfitLossData(
    grossSales: 0,
    discountTotal: 0,
    voidTotal: 0,
    netSales: 0,
    cogs: 0,
    coOrderProfit: 0,
    operatingExpenses: 0,
  );
}

class BalanceSheetData {
  final double cashAndBank;
  final double receivables;
  final double inventoryValue;
  final double pendingRefund;
  final double paylaterPayables;
  final double capitalAdded;
  final double priveWithdrawn;

  const BalanceSheetData({
    required this.cashAndBank,
    required this.receivables,
    required this.inventoryValue,
    required this.pendingRefund,
    this.paylaterPayables = 0,
    required this.capitalAdded,
    required this.priveWithdrawn,
  });

  double get totalAssets => cashAndBank + receivables + inventoryValue + pendingRefund;
  double get netCapital => capitalAdded - priveWithdrawn;
  double get retainedEarnings => totalAssets - paylaterPayables - netCapital;
  double get totalLiabilitiesAndEquity => paylaterPayables + netCapital + retainedEarnings;

  static const empty = BalanceSheetData(
    cashAndBank: 0,
    receivables: 0,
    inventoryValue: 0,
    pendingRefund: 0,
    paylaterPayables: 0,
    capitalAdded: 0,
    priveWithdrawn: 0,
  );
}

class CashLedgerRow {
  final DateTime date;
  final String refNo;
  final String accountCode;
  final String accountName;
  final String description;
  final double cashIn;
  final double cashOut;
  double runningBalance;

  CashLedgerRow({
    required this.date,
    required this.refNo,
    required this.accountCode,
    required this.accountName,
    required this.description,
    required this.cashIn,
    required this.cashOut,
    this.runningBalance = 0,
  });
}
