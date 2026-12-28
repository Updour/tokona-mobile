import 'package:sqflite/sqflite.dart';
import 'package:tokona/core/utils/id_generator.dart';

class StoreExpenseModel {
  final String id;
  final String storeId;
  final String title;
  final String category;
  final double amount;
  final String? notes;
  final DateTime createdAt;

  const StoreExpenseModel({
    required this.id,
    required this.storeId,
    required this.title,
    required this.category,
    required this.amount,
    this.notes,
    required this.createdAt,
  });

  factory StoreExpenseModel.fromMap(Map<String, dynamic> map) => StoreExpenseModel(
        id: map['id']?.toString() ?? '',
        storeId: map['store_id']?.toString() ?? '',
        title: map['title']?.toString() ?? '',
        category: map['category']?.toString() ?? 'Lainnya',
        amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
        notes: map['notes']?.toString(),
        createdAt: DateTime.tryParse(map['created_at']?.toString() ?? '') ?? DateTime.now(),
      );
}

class StoreExpenseDao {
  const StoreExpenseDao();

  static const String tableName = 'store_expenses';

  Future<void> ensureTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableName (
        id TEXT PRIMARY KEY,
        store_id TEXT NOT NULL,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        amount REAL NOT NULL DEFAULT 0,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> insert(
    DatabaseExecutor db, {
    required String storeId,
    required String title,
    required String category,
    required double amount,
    String? notes,
  }) async {
    await ensureTable(db);
    await db.insert(tableName, {
      'id': IdGenerator.generateId(prefix: 'EXP'),
      'store_id': storeId,
      'title': title.trim(),
      'category': category,
      'amount': amount,
      'notes': notes?.trim().isEmpty == true ? null : notes?.trim(),
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<StoreExpenseModel>> getByPeriod(
    DatabaseExecutor db, {
    required String storeId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    await ensureTable(db);
    final rows = await db.query(
      tableName,
      where: 'store_id = ? AND created_at >= ? AND created_at <= ?',
      whereArgs: [storeId, startDate.toIso8601String(), endDate.toIso8601String()],
      orderBy: 'created_at DESC',
    );
    return rows.map(StoreExpenseModel.fromMap).toList();
  }

  Future<double> getTotalByPeriod(
    DatabaseExecutor db, {
    required String storeId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    await ensureTable(db);
    final rows = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0.0) AS total FROM $tableName WHERE store_id = ? AND created_at >= ? AND created_at <= ?',
      [storeId, startDate.toIso8601String(), endDate.toIso8601String()],
    );
    return (rows.first['total'] as num?)?.toDouble() ?? 0.0;
  }

  Future<void> delete(DatabaseExecutor db, String id) async {
    await ensureTable(db);
    await db.delete(tableName, where: 'id = ?', whereArgs: [id]);
  }
}
