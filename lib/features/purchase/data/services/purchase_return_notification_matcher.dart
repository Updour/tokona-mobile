import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/services/native_push_notification_service.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/payment/presentation/controllers/payment_account_controller.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/pos/data/services/bank_transfer_notification_service.dart';
import 'package:tokona/features/purchase/data/daos/purchase_return_dao.dart';
import 'package:tokona/features/purchase/domain/models/captured_notification_event.dart';
import 'package:tokona/features/purchase/presentation/controllers/purchase_return_settings_controller.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';

class PurchaseReturnNotificationMatcher {
  PurchaseReturnNotificationMatcher._();

  static final _amountRegex = RegExp(r'(?:rp\.?\s*)([\d.,]{3,})', caseSensitive: false);
  static const _refundKeywords = [
    'pengembalian dana',
    'dana dikembalikan',
    'refund berhasil',
    'refund selesai',
    'dana kembali',
    'pengembalian berhasil',
    'dana telah masuk',
  ];

  static const _approveKeywords = ['pengembalian disetujui', 'retur disetujui', 'silakan kirim balik', 'ajukan pengembalian disetujui'];
  static const _rejectKeywords = ['pengembalian ditolak', 'retur ditolak', 'pengajuan ditolak', 'klaim ditolak'];

  static Future<bool> tryAutoCompleteFromMarketplace(
    Ref ref,
    CapturedNotificationEvent event,
    String storeId,
  ) async {
    if (!ref.read(purchaseReturnSettingsProvider).autoRefundFromNotification) return false;
    final full = '${event.title} ${event.text}'.toLowerCase();
    final amount = _extractAmount(full);

    if (_refundKeywords.any(full.contains)) {
      final matched = await const PurchaseReturnDao().findMatchingPendingReturn(storeId, amount: amount, textHint: full);
      if (matched == null) return false;
      await const PurchaseReturnDao().markRefunded(matched.id, autoRefunded: true);
      await _refreshAfterRefund(ref, storeId);
      await NativePushNotificationService.showPushNotification(
        id: matched.id.hashCode,
        title: 'Dana Retur Masuk Otomatis',
        body: 'Retur ${matched.invoiceNumber} (${CurrencyFormatter.format(matched.refundAmount)}) otomatis cair ke saldo toko.',
      );
      return true;
    }

    if (_approveKeywords.any(full.contains)) {
      final matched = await const PurchaseReturnDao().findMatchingPendingReturn(storeId, amount: amount, textHint: full);
      if (matched == null) return false;
      await const PurchaseReturnDao().approveReturn(matched.id);
      await NativePushNotificationService.showPushNotification(
        id: matched.id.hashCode,
        title: 'Pengajuan Retur Disetujui',
        body: 'Retur ${matched.invoiceNumber} disetujui. Silakan kirim balik / pantau pencairan.',
      );
      return true;
    }

    if (_rejectKeywords.any(full.contains)) {
      final matched = await const PurchaseReturnDao().findMatchingPendingReturn(storeId, amount: amount, textHint: full);
      if (matched == null) return false;
      await const PurchaseReturnDao().rejectReturn(matched.id, rejectReason: 'Notif marketplace: ${event.title}');
      await ref.read(productListProvider.notifier).loadProducts(storeId);
      await NativePushNotificationService.showPushNotification(
        id: matched.id.hashCode,
        title: 'Pengajuan Retur Ditolak',
        body: 'Retur ${matched.invoiceNumber} ditolak & stok barang dikembalikan.',
      );
      return true;
    }

    return false;
  }

  static Future<bool> tryAutoCompleteFromBank(
    Ref ref, {
    required CapturedNotificationEvent event,
    required String storeId,
    required String bankName,
    required double amount,
  }) async {
    if (!ref.read(purchaseReturnSettingsProvider).autoRefundFromNotification) return false;
    final matched = await const PurchaseReturnDao().findMatchingPendingReturn(
      storeId,
      amount: amount,
      textHint: '${event.title} ${event.text}',
    );
    if (matched == null) return false;

    await const PurchaseReturnDao().markRefunded(matched.id, autoRefunded: true, bankName: bankName);
    await _refreshAfterRefund(ref, storeId);
    BankTransferNotificationService.addQcLog(AutoLunasQcLogEntry(
      capturedAt: DateTime.now(),
      packageName: event.packageName,
      title: event.title,
      body: event.text,
      result: 'RETUR CAIR OTOMATIS: ${matched.invoiceNumber} ($bankName Rp ${amount.toStringAsFixed(0)})',
      matched: true,
    ));
    await NativePushNotificationService.showPushNotification(
      id: matched.id.hashCode,
      title: 'Dana Retur Masuk ($bankName)',
      body: 'Retur ${matched.invoiceNumber} senilai ${CurrencyFormatter.format(matched.refundAmount)} otomatis ditandai selesai.',
    );
    return true;
  }

  static double? _extractAmount(String text) {
    final m = _amountRegex.firstMatch(text);
    if (m == null) return null;
    final digits = (m.group(1) ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return double.tryParse(digits);
  }

  static Future<void> _refreshAfterRefund(Ref ref, String storeId) async {
    await ref.read(paymentAccountListProvider.notifier).loadAccounts(storeId);
    ref.read(reportControllerProvider.notifier).loadReport(storeId);
  }
}
