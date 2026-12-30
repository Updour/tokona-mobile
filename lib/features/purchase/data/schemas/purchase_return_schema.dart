import 'package:sqflite/sqflite.dart';
import 'package:tokona/core/database/database_tables.dart';

class PurchaseReturnSchema {
  PurchaseReturnSchema._();

  static const String createTableQuery = '''
    CREATE TABLE IF NOT EXISTS ${DatabaseTables.purchaseReturns} (
      id TEXT PRIMARY KEY,
      store_id TEXT NOT NULL,
      purchase_id TEXT NOT NULL,
      invoice_number TEXT NOT NULL,
      supplier_name TEXT,
      platform TEXT,
      device_tag TEXT,
      payment_account TEXT,
      return_type TEXT NOT NULL DEFAULT 'return_goods_refund',
      status TEXT NOT NULL DEFAULT 'requested',
      reason TEXT NOT NULL,
      notes TEXT,
      proof_image_path TEXT,
      return_tracking_number TEXT,
      refund_amount REAL NOT NULL DEFAULT 0.0,
      deduct_stock INTEGER NOT NULL DEFAULT 1,
      items_json TEXT NOT NULL DEFAULT '[]',
      return_deadline TEXT,
      auto_refunded INTEGER NOT NULL DEFAULT 0,
      received_at TEXT,
      refunded_at TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL
    )
  ''';

  static Future<void> create(DatabaseExecutor db) async {
    await db.execute(createTableQuery);
    await db.execute('CREATE INDEX IF NOT EXISTS idx_purchase_returns_store ON ${DatabaseTables.purchaseReturns} (store_id, status)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_purchase_returns_purchase ON ${DatabaseTables.purchaseReturns} (purchase_id)');
  }
}
