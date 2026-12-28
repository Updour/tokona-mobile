import 'package:intl/intl.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/pos/domain/models/sale_model.dart';
import 'package:tokona/features/pos/presentation/utils/receipt_thermal_formatter.dart';
import 'package:tokona/features/settings/domain/models/app_preferences.dart';

class ReceiptTextFormatter {
  ReceiptTextFormatter._();

  /// Format struk untuk teks, WhatsApp, atau salin ke clipboard
  static String formatReceipt({
    required SaleModel sale,
    required String storeName,
    String? cashierName,
    String? customerName,
    String? customerPhone,
    String? storeAddress,
    String? storePhone,
    AppPreferences? prefs,
    bool forWhatsApp = true,
  }) {
    final p = prefs ?? const AppPreferences();

    if (forWhatsApp && !p.printerMonospaceWhatsApp) {
      return _formatCleanWhatsApp(
        sale: sale,
        storeName: storeName,
        storeAddress: storeAddress,
        storePhone: storePhone,
        cashierName: cashierName,
        prefs: p,
      );
    }

    final thermalText = ReceiptThermalFormatter.formatThermalReceipt(
      sale: sale,
      storeName: storeName,
      storeAddress: storeAddress,
      storePhone: storePhone,
      cashierName: cashierName,
      customerPhone: customerPhone,
      prefs: p,
    ).trim();

    final buffer = StringBuffer();

    if (forWhatsApp && p.printerMonospaceWhatsApp) {
      buffer.writeln('*BUKTI NOTA PEMBELIAN RESMI*');
      buffer.writeln('```');
      buffer.writeln(thermalText);
      buffer.writeln('```');
      buffer.writeln('_Terima kasih telah berbelanja! Simpan nota ini sebagai bukti resmi transaksi._');
    } else {
      buffer.writeln(thermalText);
    }

    return buffer.toString();
  }

  static String _formatCleanWhatsApp({
    required SaleModel sale,
    required String storeName,
    String? storeAddress,
    String? storePhone,
    String? cashierName,
    required AppPreferences prefs,
  }) {
    final df = DateFormat('dd/MM/yyyy HH:mm');
    final b = StringBuffer();
    final headerTitle = (prefs.printerHeaderTitle != null && prefs.printerHeaderTitle!.trim().isNotEmpty)
        ? prefs.printerHeaderTitle!.trim()
        : storeName;
    b.writeln('*${headerTitle.toUpperCase()}*');
    if (prefs.printerHeaderSubtitle != null && prefs.printerHeaderSubtitle!.trim().isNotEmpty) {
      b.writeln('_${prefs.printerHeaderSubtitle!.trim()}_');
    }
    if (storeAddress != null && storeAddress.trim().isNotEmpty) b.writeln(storeAddress.trim());
    if (storePhone != null && storePhone.trim().isNotEmpty) b.writeln('WA: ${storePhone.trim()}');
    b.writeln('----------------------');
    b.writeln('Nota: *${sale.invoiceNumber}*');
    b.writeln('Tgl: ${df.format(sale.createdAt)}');
    if (cashierName != null && cashierName.isNotEmpty) b.writeln('Kasir: $cashierName');
    b.writeln('----------------------');
    for (var i = 0; i < sale.items.length; i++) {
      final it = sale.items[i];
      final qty = it.quantity % 1 == 0 ? it.quantity.toInt().toString() : it.quantity.toString();
      b.writeln('${i + 1}. ${it.productName}');
      b.writeln('   $qty ${it.unitName} x ${CurrencyFormatter.format(it.unitPrice)} = *${CurrencyFormatter.format(it.subtotal)}*');
    }
    b.writeln('----------------------');
    if (sale.discountAmount > 0) {
      b.writeln('Subtotal: ${CurrencyFormatter.format(sale.totalAmount)}');
      b.writeln('Diskon: -${CurrencyFormatter.format(sale.discountAmount)}');
    }
    b.writeln('*TOTAL: ${CurrencyFormatter.format(sale.finalAmount)}*');
    b.writeln('Metode: ${sale.paymentMethod}');
    b.writeln('Status: *${sale.isKasbon ? 'BELUM LUNAS' : 'LUNAS'}*');
    b.writeln('----------------------');
    b.writeln('_${prefs.printerFooterMessage}_');
    if (prefs.printerFooterPolicy != null && prefs.printerFooterPolicy!.trim().isNotEmpty) {
      b.writeln(prefs.printerFooterPolicy!.trim());
    }
    if (prefs.printerFooterSocial != null && prefs.printerFooterSocial!.trim().isNotEmpty) {
      b.writeln(prefs.printerFooterSocial!.trim());
    }
    return b.toString().trim();
  }
}

