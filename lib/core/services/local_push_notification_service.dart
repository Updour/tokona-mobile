import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalPushNotificationService {
  static final LocalPushNotificationService instance = LocalPushNotificationService._();
  LocalPushNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _isInitialized = false;
  void Function(String? payload)? onTapPayload;
  String? pendingPayload;

  Future<void> init() async {
    if (_isInitialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(initSettings, onDidReceiveNotificationResponse: (resp) {
      final payload = resp.payload;
      if (payload == null || payload.isEmpty) return;
      if (onTapPayload != null) {
        onTapPayload!(payload);
      } else {
        pendingPayload = payload;
      }
    });

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();

    _isInitialized = true;
  }

  Future<bool> _markSentToday(String key) async {
    final now = DateTime.now();
    final today = '${now.year}-${now.month}-${now.day}';
    final prefs = await SharedPreferences.getInstance();
    final prefKey = 'local_notif_day_$key';
    if (prefs.getString(prefKey) == today) return false;
    await prefs.setString(prefKey, today);
    return true;
  }

  Future<void> showPaylaterNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await init();
    if (!await _markSentToday('paylater_$id')) return;

    const androidDetails = AndroidNotificationDetails(
      'tokona_paylater_channel',
      'Pengingat Tagihan Paylater',
      channelDescription: 'Pengingat otomatis tagihan Paylater toko',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
      enableVibration: true,
    );

    await _plugin.show(id, title, body, const NotificationDetails(android: androidDetails), payload: payload);
  }

  Future<void> showDeliveryNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await init();

    const androidDetails = AndroidNotificationDetails(
      'tokona_delivery_channel',
      'Status Pengiriman Ekspedisi',
      channelDescription: 'Notifikasi saat paket kulakan sudah tiba atau diterima',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
      enableVibration: true,
    );

    await _plugin.show(id, title, body, const NotificationDetails(android: androidDetails), payload: payload);
  }

  Future<void> showStaleStockNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await init();
    if (!await _markSentToday('stale_stock_$id')) return;

    const androidDetails = AndroidNotificationDetails(
      'tokona_stale_stock_channel',
      'Pengingat Stok Lama',
      channelDescription: 'Notifikasi status bar jika ada barang lama belum terjual',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
    );

    await _plugin.show(id, title, body, const NotificationDetails(android: androidDetails), payload: payload);
  }

  Future<void> cancel(int id) async {
    await init();
    await _plugin.cancel(id);
  }

  Future<void> cancelAll() async {
    await init();
    await _plugin.cancelAll();
  }
}
