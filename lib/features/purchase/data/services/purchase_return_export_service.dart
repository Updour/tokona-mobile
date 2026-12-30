import 'package:intl/intl.dart';
import 'package:tokona/features/purchase/domain/models/purchase_return_model.dart';

class PurchaseReturnExportService {
  PurchaseReturnExportService._();

  static String buildCsv(List<PurchaseReturnModel> items) {
    final df = DateFormat('yyyy-MM-dd HH:mm');
    final buf = StringBuffer('Tanggal,No Faktur,Supplier/Platform,Tipe Retur,Status,Resi Balik,Nominal Refund,Auto-Cair,Alasan\n');
    for (final r in items) {
      final party = (r.supplierName ?? r.platform ?? 'Supplier').replaceAll(',', ' ');
      final reason = r.reason.replaceAll(',', ' ');
      final resi = (r.returnTrackingNumber ?? '-').replaceAll(',', ' ');
      buf.writeln(
        '${df.format(r.createdAt)},${r.invoiceNumber},$party,${r.returnType.label},${r.status.label},$resi,${r.refundAmount.toStringAsFixed(0)},${r.autoRefunded ? "Ya" : "Tidak"},$reason',
      );
    }
    return buf.toString();
  }
}
