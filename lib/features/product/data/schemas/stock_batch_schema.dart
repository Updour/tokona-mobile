class StockBatchSchema {
  static const String tableName = 'stock_batches';

  static const String createTable = '''
    CREATE TABLE IF NOT EXISTS $tableName (
      id TEXT PRIMARY KEY,
      store_id TEXT NOT NULL,
      product_id TEXT NOT NULL,
      purchase_id TEXT,
      invoice_number TEXT,
      qty_remaining REAL NOT NULL DEFAULT 0,
      unit_cost REAL NOT NULL DEFAULT 0,
      created_at TEXT NOT NULL
    )
  ''';

  static const String createProductIdx = '''
    CREATE INDEX IF NOT EXISTS idx_stock_batches_product
    ON $tableName (product_id, qty_remaining, created_at)
  ''';
}
