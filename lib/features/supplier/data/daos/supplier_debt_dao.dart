import 'package:sqflite/sqflite.dart';

class SupplierDebtItem {
  final String id;
  final String storeId;
  final String supplierName;
  final double amount;
  final DateTime dueDate;
  final String status; // 'UNPAID' | 'PAID'
  final String? notes;
  final DateTime createdAt;

  const SupplierDebtItem({
    required this.id,
    required this.storeId,
    required this.supplierName,
    required this.amount,
    required this.dueDate,
    required this.status,
    this.notes,
    required this.createdAt,
  });

  bool get isPaid => status == 'PAID';
  int get daysUntilDue => dueDate.difference(DateTime.now()).inDays;
  bool get isOverdue => !isPaid && DateTime.now().isAfter(dueDate);
}

class SupplierDebtDao {
  const SupplierDebtDao();

  static const tableName = 'supplier_debts';

  Future<void> ensureTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableName (
        id TEXT PRIMARY KEY,
        store_id TEXT NOT NULL,
        supplier_name TEXT NOT NULL,
        amount REAL NOT NULL DEFAULT 0.0,
        due_date TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'UNPAID',
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<List<SupplierDebtItem>> getAll(DatabaseExecutor db, {required String storeId}) async {
    await ensureTable(db);
    final rows = await db.query(tableName, where: 'store_id = ?', whereArgs: [storeId], orderBy: 'status DESC, due_date ASC');
    return rows
        .map((r) => SupplierDebtItem(
              id: '${r['id'] ?? ''}',
              storeId: '${r['store_id'] ?? ''}',
              supplierName: '${r['supplier_name'] ?? 'Supplier'}',
              amount: (r['amount'] as num?)?.toDouble() ?? 0,
              dueDate: DateTime.tryParse('${r['due_date'] ?? ''}') ?? DateTime.now(),
              status: '${r['status'] ?? 'UNPAID'}',
              notes: r['notes']?.toString(),
              createdAt: DateTime.tryParse('${r['created_at'] ?? ''}') ?? DateTime.now(),
            ))
        .toList();
  }

  Future<double> getTotalUnpaid(DatabaseExecutor db, {required String storeId}) async {
    await ensureTable(db);
    final r = await db.rawQuery("SELECT COALESCE(SUM(amount), 0.0) AS v FROM $tableName WHERE store_id = ? AND status = 'UNPAID'", [storeId]);
    return (r.first['v'] as num?)?.toDouble() ?? 0;
  }

  Future<void> insert(
    DatabaseExecutor db, {
    required String storeId,
    required String supplierName,
    required double amount,
    required DateTime dueDate,
    String? notes,
  }) async {
    await ensureTable(db);
    await db.insert(tableName, {
      'id': 'SD-${DateTime.now().microsecondsSinceEpoch}',
      'store_id': storeId,
      'supplier_name': supplierName.trim(),
      'amount': amount,
      'due_date': dueDate.toIso8601String(),
      'status': 'UNPAID',
      'notes': notes?.trim().isEmpty == true ? null : notes?.trim(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> markPaid(DatabaseExecutor db, {required String id}) async {
    await ensureTable(db);
    await db.update(tableName, {'status': 'PAID'}, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> delete(DatabaseExecutor db, {required String id}) async {
    await ensureTable(db);
    await db.delete(tableName, where: 'id = ?', whereArgs: [id]);
  }
}
