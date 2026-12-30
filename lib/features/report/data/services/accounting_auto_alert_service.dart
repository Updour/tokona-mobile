import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/services/native_push_notification_service.dart';
import 'package:tokona/features/report/data/daos/accounting_journal_dao.dart';
import 'package:tokona/features/report/data/daos/financial_statement_dao.dart';
import 'package:tokona/features/report/data/services/accounting_ai_service.dart';

class AccountingAutoAlertService {
  AccountingAutoAlertService._();

  static const _lastSentPrefix = 'acc_ai_last_alert_';

  static Future<void> checkAndNotify(String storeId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool('acc_enabled') ?? true;
      final showAi = prefs.getBool('acc_show_ai') ?? true;
      final autoNotif = prefs.getBool('acc_ai_auto_notif') ?? true;
      if (!enabled || !showAi || !autoNotif) return;

      final cooldownHrs = prefs.getInt('acc_ai_cooldown_hrs') ?? 6;
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, 1);
      final end = DateTime(now.year, now.month, now.day, 23, 59, 59);

      final db = await AppDatabase.instance.database;
      const fDao = FinancialStatementDao();
      const jDao = AccountingJournalDao();
      final pl = await fDao.getProfitLoss(db, storeId: storeId, startDate: start, endDate: end);
      final bs = await fDao.getBalanceSheet(db, storeId: storeId);
      final journals = await jDao.getJournalEntries(db, storeId: storeId, startDate: start, endDate: end);
      final tb = jDao.buildTrialBalance(journals);

      final anomalies = AccountingAiService.detectAnomalies(pl: pl, bs: bs, trialBalance: tb);
      if (anomalies.isEmpty) return;

      final top = anomalies.firstWhere((a) => a.isCritical, orElse: () => anomalies.first);
      final key = '$_lastSentPrefix${top.title.hashCode}';
      final lastMs = prefs.getInt(key) ?? 0;
      if (now.millisecondsSinceEpoch - lastMs < cooldownHrs * 3600 * 1000) return;

      await prefs.setInt(key, now.millisecondsSinceEpoch);
      await NativePushNotificationService.showPushNotification(
        id: 8800 + (top.title.hashCode.abs() % 500),
        title: top.title,
        body: top.detail,
        trackingKey: '$key-${now.day}-${now.hour}',
      );
    } catch (e) {
      debugPrint('AccountingAutoAlertService error: $e');
    }
  }
}
