import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/features/ai_copilot/presentation/widgets/ai_copilot_proof_card.dart';

class AiCopilotProofService {
  AiCopilotProofService._();

  static Future<List<PendingTransferInvoice>> loadPending(String storeId) async {
    final db = await AppDatabase.instance.database;
    final rows = await db.rawQuery('''
      SELECT id, ${DatabaseTables.columnSaleInvoiceNumber} AS inv, ${DatabaseTables.columnSaleCustomerName} AS cname,
             ${DatabaseTables.columnSaleFinalAmount} AS amt, ${DatabaseTables.columnSalePaymentMethod} AS method
      FROM ${DatabaseTables.sales}
      WHERE ${DatabaseTables.columnSaleStoreId} = ? AND UPPER(${DatabaseTables.columnSaleStatus}) = 'PENDING_TRANSFER'
      ORDER BY ${DatabaseTables.columnCreatedAt} DESC LIMIT 10
    ''', [storeId]);
    return rows
        .map((r) => PendingTransferInvoice(
              id: '${r['id']}',
              invoiceNumber: '${r['inv'] ?? '-'}',
              customerName: (r['cname']?.toString().isNotEmpty == true) ? '${r['cname']}' : 'Umum',
              amount: (r['amt'] as num?)?.toDouble() ?? 0,
              paymentMethod: '${r['method'] ?? 'Transfer'}',
            ))
        .toList();
  }

  static Future<void> markPaidWithProof({required String saleId, required double amount, required String imagePath}) async {
    final db = await AppDatabase.instance.database;
    await db.rawUpdate(
      'UPDATE ${DatabaseTables.sales} SET ${DatabaseTables.columnSaleStatus} = ?, ${DatabaseTables.columnSaleCashPaid} = ?, ${DatabaseTables.columnSaleImagePath} = ? WHERE id = ?',
      ['COMPLETED', amount, imagePath, saleId],
    );
  }
}
