import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/services/whatsapp_service.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/pos/domain/models/sale_model.dart';
import 'package:tokona/features/pos/presentation/utils/receipt_text_formatter.dart';
import 'package:tokona/features/pos/presentation/utils/receipt_thermal_formatter.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_receipt_paper_card.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_thermal_print_dialog.dart';
import 'package:tokona/features/pos/presentation/widgets/whatsapp_phone_input_dialog.dart';
import 'package:tokona/features/settings/domain/models/app_preferences.dart';
import 'package:tokona/features/settings/presentation/controllers/app_preferences_controller.dart';
import 'package:tokona/features/settings/presentation/widgets/thermal_printer_settings_sheet.dart';

class PosReceiptDialog extends ConsumerWidget {
  final SaleModel sale;
  final String storeName;
  final String? cashierName;
  final String? customerPhone;
  final String? storeAddress;
  final String? storePhone;

  const PosReceiptDialog({
    super.key,
    required this.sale,
    required this.storeName,
    this.cashierName,
    this.customerPhone,
    this.storeAddress,
    this.storePhone,
  });

  static Future<void> show(
    BuildContext context, {
    required SaleModel sale, required String storeName,
    String? cashierName, String? customerPhone, String? storeAddress, String? storePhone,
  }) {
    return showDialog<void>(
      context: context, barrierDismissible: false,
      builder: (context) => PosReceiptDialog(
        sale: sale, storeName: storeName, cashierName: cashierName,
        customerPhone: customerPhone, storeAddress: storeAddress, storePhone: storePhone,
      ),
    );
  }

  String? get _effectivePhone => (customerPhone != null && customerPhone!.trim().isNotEmpty)
      ? customerPhone!.trim()
      : (sale.customerPhone != null && sale.customerPhone!.trim().isNotEmpty ? sale.customerPhone!.trim() : null);

  String _getThermalReceiptText(AppPreferences prefs) => ReceiptThermalFormatter.formatThermalReceipt(
        sale: sale,
        storeName: storeName,
        storeAddress: storeAddress,
        storePhone: storePhone,
        cashierName: cashierName,
        customerPhone: _effectivePhone,
        prefs: prefs,
      );

  String _getWhatsAppReceiptText(AppPreferences prefs) => ReceiptTextFormatter.formatReceipt(
        sale: sale,
        storeName: storeName,
        cashierName: cashierName,
        customerName: sale.customerName,
        customerPhone: _effectivePhone,
        storeAddress: storeAddress,
        storePhone: storePhone,
        prefs: prefs,
        forWhatsApp: true,
      );

  void _copyReceiptText(BuildContext context, AppPreferences prefs) {
    Clipboard.setData(ClipboardData(text: _getThermalReceiptText(prefs)));
    HapticFeedback.lightImpact();
    AppToast.showSuccess(context, 'Teks struk berhasil disalin ke clipboard');
  }

  Future<void> _handleSendWhatsApp(BuildContext context, AppPreferences prefs) async {
    final receiptText = _getWhatsAppReceiptText(prefs);
    final phone = _effectivePhone;
    if (phone != null && phone.isNotEmpty) {
      HapticFeedback.lightImpact();
      AppToast.showInfo(context, 'Membuka WhatsApp ke $phone...');
      final launched = await WhatsAppService.sendReceipt(phone: phone, message: receiptText);
      if (!launched && context.mounted) {
        AppToast.showWarning(context, 'Tidak dapat membuka WhatsApp. Teks nota telah disalin.');
        Clipboard.setData(ClipboardData(text: receiptText));
      }
      return;
    }
    WhatsAppPhoneInputDialog.show(context, receiptText: receiptText);
  }

  void _handlePrintThermal(BuildContext context, AppPreferences prefs) {
    HapticFeedback.lightImpact();
    final bytes = ReceiptThermalFormatter.generateEscPosBytes(
      sale: sale, storeName: storeName, storeAddress: storeAddress,
      storePhone: storePhone, cashierName: cashierName, customerPhone: _effectivePhone, prefs: prefs,
    );
    PosThermalPrintDialog.show(context, prefs: prefs, byteCount: bytes.length);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPreferencesProvider);
    final thermalText = _getThermalReceiptText(prefs);
    final mediaQuery = MediaQuery.of(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 420,
          maxHeight: mediaQuery.size.height * 0.90,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check_rounded, color: AppColors.success, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Transaksi Berhasil!',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                          ),
                          Text(
                            'Nota: ${sale.invoiceNumber}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.tune_rounded, color: AppColors.textSecondary, size: 20),
                      tooltip: 'Atur Struk & Printer',
                      onPressed: () => ThermalPrinterSettingsSheet.show(context),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: AppColors.textSecondary, size: 20),
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: PosReceiptPaperCard(thermalText: thermalText),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _handlePrintThermal(context, prefs),
                            icon: const Icon(Icons.print_outlined, size: 15),
                            label: const Text('Cetak', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                            style: OutlinedButton.styleFrom(foregroundColor: AppColors.textPrimary, padding: const EdgeInsets.symmetric(vertical: 9), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _handleSendWhatsApp(context, prefs),
                            icon: const Icon(Icons.send_outlined, size: 14, color: Color(0xFF15803D)),
                            label: const Text('WhatsApp', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF15803D))),
                            style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF86EFAC)), backgroundColor: const Color(0xFFF0FDF4), padding: const EdgeInsets.symmetric(vertical: 9), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _copyReceiptText(context, prefs),
                            icon: const Icon(Icons.copy_rounded, size: 14),
                            label: const Text('Salin', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                            style: OutlinedButton.styleFrom(foregroundColor: AppColors.textPrimary, padding: const EdgeInsets.symmetric(vertical: 9), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                        child: const Text('Selesai', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
