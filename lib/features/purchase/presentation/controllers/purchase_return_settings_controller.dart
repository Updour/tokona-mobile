import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PurchaseReturnSettings {
  final int returnWindowDays;
  final int returnShipDays;
  final bool autoRefundFromNotification;

  const PurchaseReturnSettings({
    this.returnWindowDays = 3,
    this.returnShipDays = 5,
    this.autoRefundFromNotification = true,
  });

  PurchaseReturnSettings copyWith({
    int? returnWindowDays,
    int? returnShipDays,
    bool? autoRefundFromNotification,
  }) =>
      PurchaseReturnSettings(
        returnWindowDays: returnWindowDays ?? this.returnWindowDays,
        returnShipDays: returnShipDays ?? this.returnShipDays,
        autoRefundFromNotification: autoRefundFromNotification ?? this.autoRefundFromNotification,
      );
}

final purchaseReturnSettingsProvider = StateNotifierProvider<PurchaseReturnSettingsNotifier, PurchaseReturnSettings>(
  (ref) => PurchaseReturnSettingsNotifier(),
);

class PurchaseReturnSettingsNotifier extends StateNotifier<PurchaseReturnSettings> {
  static const _kWindow = 'tokona_return_window_days';
  static const _kShip = 'tokona_return_ship_days';
  static const _kAuto = 'tokona_return_auto_notif';

  PurchaseReturnSettingsNotifier() : super(const PurchaseReturnSettings()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = PurchaseReturnSettings(
      returnWindowDays: (prefs.getInt(_kWindow) ?? 3).clamp(1, 30),
      returnShipDays: (prefs.getInt(_kShip) ?? 5).clamp(1, 14),
      autoRefundFromNotification: prefs.getBool(_kAuto) ?? true,
    );
  }

  Future<void> updateSettings({int? returnWindowDays, int? returnShipDays, bool? autoRefundFromNotification}) async {
    final next = state.copyWith(
      returnWindowDays: returnWindowDays,
      returnShipDays: returnShipDays,
      autoRefundFromNotification: autoRefundFromNotification,
    );
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kWindow, next.returnWindowDays);
    await prefs.setInt(_kShip, next.returnShipDays);
    await prefs.setBool(_kAuto, next.autoRefundFromNotification);
  }
}
