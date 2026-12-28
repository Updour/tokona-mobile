import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/pos/domain/models/sale_model.dart';

class BankTransferMatchResult {
  final String bankName;
  final double amount;

  const BankTransferMatchResult({required this.bankName, required this.amount});
}

class AutoLunasQcLogEntry {
  final DateTime capturedAt;
  final String packageName;
  final String title;
  final String body;
  final String result;
  final bool matched;

  const AutoLunasQcLogEntry({
    required this.capturedAt,
    required this.packageName,
    required this.title,
    required this.body,
    required this.result,
    required this.matched,
  });
}

class BankTransferNotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifs = FlutterLocalNotificationsPlugin();
  static final List<AutoLunasQcLogEntry> recentLogs = [];

  static void addQcLog(AutoLunasQcLogEntry entry) {
    recentLogs.insert(0, entry);
    if (recentLogs.length > 25) {
      recentLogs.removeRange(25, recentLogs.length);
    }
  }

  static BankTransferMatchResult? parseBankNotification({
    required String packageName,
    required String title,
    required String body,
  }) {
    final text = '$title $body'.toLowerCase();
    final isIncoming = text.contains('transfer masuk') ||
        text.contains('menerima transfer') ||
        text.contains('pembayaran masuk') ||
        text.contains('dana masuk') ||
        text.contains('uang masuk') ||
        text.contains('saldo masuk') ||
        text.contains('berhasil menerima') ||
        text.contains('dana diterima') ||
        text.contains('pembayaran diterima') ||
        text.contains('menerima pembayaran') ||
        text.contains('pembayaran qr') ||
        text.contains('kredit') ||
        (text.contains('qris') && (text.contains('masuk') || text.contains('berhasil') || text.contains('diterima')));
    if (!isIncoming) return null;

    final match = RegExp(r'(?:rp\.?|idr)\s*([0-9][0-9.,]*)', caseSensitive: false).firstMatch(text);
    if (match == null) return null;

    final raw = match.group(1)!.trim().replaceFirst(RegExp(r'[.,]00$'), '');
    final rawNum = raw.replaceAll('.', '').replaceAll(',', '');
    final amount = double.tryParse(rawNum) ?? 0;
    if (amount <= 0) return null;

    final pkg = packageName.toLowerCase();
    String bankName = 'Transfer Bank';
    if (pkg.contains('seabank') || text.contains('seabank')) {
      bankName = 'SeaBank';
    } else if (pkg.contains('bca') || text.contains('bca')) {
      bankName = 'BCA';
    } else if (pkg.contains('bri') || text.contains('brimo') || text.contains('bri')) {
      bankName = 'BRI';
    } else if (pkg.contains('mandiri') || pkg.contains('livin') || text.contains('mandiri')) {
      bankName = 'Mandiri';
    } else if (pkg.contains('bni') || text.contains('bni')) {
      bankName = 'BNI';
    } else if (pkg.contains('bsi') || text.contains('bsi')) {
      bankName = 'BSI';
    } else if (pkg.contains('jago') || text.contains('jago')) {
      bankName = 'Bank Jago';
    } else if (pkg.contains('cimb') || pkg.contains('octo') || text.contains('cimb')) {
      bankName = 'CIMB';
    } else if (pkg.contains('dana') || text.contains('dana')) {
      bankName = 'DANA';
    } else if (pkg.contains('gopay') || pkg.contains('gojek') || text.contains('gopay')) {
      bankName = 'GoPay';
    } else if (pkg.contains('ovo') || text.contains('ovo')) {
      bankName = 'OVO';
    } else if (text.contains('qris')) {
      bankName = 'QRIS';
    }

    return BankTransferMatchResult(bankName: bankName, amount: amount);
  }

  static SaleModel? findMatchingPendingSale(List<SaleModel> sales, double amount) {
    for (final s in sales) {
      if (!s.isVoided && s.status.toUpperCase() == 'PENDING_TRANSFER' && (s.finalAmount - amount).abs() < 1.0) {
        return s;
      }
    }
    for (final s in sales) {
      if (!s.isVoided && s.isKasbon && (s.finalAmount - amount).abs() < 1.0) {
        return s;
      }
    }
    return null;
  }

  static Future<void> showAutoLunasNotification({
    required String invoiceNumber,
    required String bankName,
    required double amount,
  }) async {
    try {
      const androidDetails = AndroidNotificationDetails(
        'tokona_auto_lunas',
        'Konfirmasi Transfer Otomatis',
        importance: Importance.high,
        priority: Priority.high,
      );
      await _localNotifs.show(
        invoiceNumber.hashCode,
        'Transfer Masuk ${CurrencyFormatter.format(amount)} ($bankName)',
        'Nota $invoiceNumber otomatis ditandai LUNAS.',
        const NotificationDetails(android: androidDetails),
      );
    } catch (e) {
      debugPrint('[BankTransferNotif] Local notif error: $e');
    }
  }
}
