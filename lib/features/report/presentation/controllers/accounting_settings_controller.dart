import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccountingSettings {
  final bool enabled;
  final bool showTax;
  final double taxRatePct;
  final String taxLabel;
  final bool showHealthAlert;
  final bool showBankReconcile;
  final bool showJournalTabs;
  final bool showManualJournal;
  final bool showPeriodLock;
  final bool showAiAnalyst;
  final bool aiAutoNotif;
  final int aiNotifCooldownHours;

  const AccountingSettings({
    this.enabled = true,
    this.showTax = true,
    this.taxRatePct = 0.5,
    this.taxLabel = 'PPh Final UMKM',
    this.showHealthAlert = true,
    this.showBankReconcile = true,
    this.showJournalTabs = true,
    this.showManualJournal = true,
    this.showPeriodLock = true,
    this.showAiAnalyst = true,
    this.aiAutoNotif = true,
    this.aiNotifCooldownHours = 6,
  });

  AccountingSettings copyWith({
    bool? enabled,
    bool? showTax,
    double? taxRatePct,
    String? taxLabel,
    bool? showHealthAlert,
    bool? showBankReconcile,
    bool? showJournalTabs,
    bool? showManualJournal,
    bool? showPeriodLock,
    bool? showAiAnalyst,
    bool? aiAutoNotif,
    int? aiNotifCooldownHours,
  }) =>
      AccountingSettings(
        enabled: enabled ?? this.enabled,
        showTax: showTax ?? this.showTax,
        taxRatePct: taxRatePct ?? this.taxRatePct,
        taxLabel: taxLabel ?? this.taxLabel,
        showHealthAlert: showHealthAlert ?? this.showHealthAlert,
        showBankReconcile: showBankReconcile ?? this.showBankReconcile,
        showJournalTabs: showJournalTabs ?? this.showJournalTabs,
        showManualJournal: showManualJournal ?? this.showManualJournal,
        showPeriodLock: showPeriodLock ?? this.showPeriodLock,
        showAiAnalyst: showAiAnalyst ?? this.showAiAnalyst,
        aiAutoNotif: aiAutoNotif ?? this.aiAutoNotif,
        aiNotifCooldownHours: aiNotifCooldownHours ?? this.aiNotifCooldownHours,
      );
}

final accountingSettingsProvider = StateNotifierProvider<AccountingSettingsNotifier, AccountingSettings>(
  (ref) => AccountingSettingsNotifier(),
);

class AccountingSettingsNotifier extends StateNotifier<AccountingSettings> {
  AccountingSettingsNotifier() : super(const AccountingSettings()) {
    _load();
  }

  static const _kEnabled = 'acc_enabled';
  static const _kShowTax = 'acc_show_tax';
  static const _kTaxRate = 'acc_tax_rate_pct';
  static const _kTaxLabel = 'acc_tax_label';
  static const _kHealth = 'acc_show_health';
  static const _kReconcile = 'acc_show_reconcile';
  static const _kJournals = 'acc_show_journals';
  static const _kManual = 'acc_show_manual';
  static const _kLock = 'acc_show_lock';
  static const _kAi = 'acc_show_ai';
  static const _kAiNotif = 'acc_ai_auto_notif';
  static const _kAiCooldown = 'acc_ai_cooldown_hrs';

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!mounted) return;
    state = AccountingSettings(
      enabled: p.getBool(_kEnabled) ?? true,
      showTax: p.getBool(_kShowTax) ?? true,
      taxRatePct: p.getDouble(_kTaxRate) ?? 0.5,
      taxLabel: p.getString(_kTaxLabel) ?? 'PPh Final UMKM',
      showHealthAlert: p.getBool(_kHealth) ?? true,
      showBankReconcile: p.getBool(_kReconcile) ?? true,
      showJournalTabs: p.getBool(_kJournals) ?? true,
      showManualJournal: p.getBool(_kManual) ?? true,
      showPeriodLock: p.getBool(_kLock) ?? true,
      showAiAnalyst: p.getBool(_kAi) ?? true,
      aiAutoNotif: p.getBool(_kAiNotif) ?? true,
      aiNotifCooldownHours: p.getInt(_kAiCooldown) ?? 6,
    );
  }

  Future<void> update(AccountingSettings Function(AccountingSettings current) fn) async {
    final next = fn(state);
    state = next;
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kEnabled, next.enabled);
    await p.setBool(_kShowTax, next.showTax);
    await p.setDouble(_kTaxRate, next.taxRatePct);
    await p.setString(_kTaxLabel, next.taxLabel);
    await p.setBool(_kHealth, next.showHealthAlert);
    await p.setBool(_kReconcile, next.showBankReconcile);
    await p.setBool(_kJournals, next.showJournalTabs);
    await p.setBool(_kManual, next.showManualJournal);
    await p.setBool(_kLock, next.showPeriodLock);
    await p.setBool(_kAi, next.showAiAnalyst);
    await p.setBool(_kAiNotif, next.aiAutoNotif);
    await p.setInt(_kAiCooldown, next.aiNotifCooldownHours);
  }
}
