import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:tokona/core/services/local_push_notification_service.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/dashboard/domain/models/app_notification_item.dart';
import 'package:tokona/features/payment/presentation/controllers/paylater_settlement_controller.dart';
import 'package:tokona/features/pos/presentation/controllers/held_cart_controller.dart';
import 'package:tokona/features/pos/presentation/controllers/sale_history_controller.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/purchase/data/daos/purchase_return_dao.dart';
import 'package:tokona/features/purchase/domain/models/purchase_return_model.dart';
import 'package:tokona/features/purchase/presentation/controllers/active_orders_controller.dart';
import 'package:tokona/features/purchase/presentation/controllers/purchase_controller.dart';
import 'package:tokona/features/settings/presentation/controllers/app_preferences_controller.dart';

final pendingReturnsNotifProvider = FutureProvider<List<PurchaseReturnModel>>((ref) async {
  ref.watch(purchaseControllerProvider);
  final storeId = ref.watch(authProvider).currentStore?.id;
  if (storeId == null) return const [];
  return const PurchaseReturnDao().getPendingReturns(storeId);
});

final notificationListProvider = Provider<List<AppNotificationItem>>((ref) {
  final sales = ref.watch(saleHistoryControllerProvider).sales;
  final products = ref.watch(productListProvider).products;
  final heldOrders = ref.watch(heldCartProvider);
  final activeOrders = ref.watch(activeOrdersProvider);
  final purchaseState = ref.watch(purchaseControllerProvider);
  final pendingReturns = ref.watch(pendingReturnsNotifProvider).valueOrNull ?? const [];
  final settlementState = ref.watch(paylaterSettlementProvider);
  final prefs = ref.watch(appPreferencesProvider);
  final now = DateTime.now();
  final todayDate = DateTime(now.year, now.month, now.day);

  final List<AppNotificationItem> items = [];
  final seenStockNames = <String>{};
  final staleNames = <String>[];
  final lastSoldByProduct = <String, DateTime>{};
  for (final s in sales) {
    if (s.isVoided) continue;
    for (final it in s.items) {
      final prev = lastSoldByProduct[it.productId];
      if (prev == null || s.createdAt.isAfter(prev)) lastSoldByProduct[it.productId] = s.createdAt;
    }
  }

  // 1. Kasbon Jatuh Tempo & Mendekati Tempo
  for (final s in sales) {
    if (!s.isKasbon || s.isVoided || s.dueDate == null) continue;
    final due = s.dueDate!;
    final dueDay = DateTime(due.year, due.month, due.day);

    if (dueDay.isBefore(todayDate)) {
      final daysLate = todayDate.difference(dueDay).inDays;
      items.add(AppNotificationItem(
        id: 'kasbon_late_${s.id}',
        title: 'Kasbon Telat: ${s.customerName ?? "Pelanggan"}',
        body: '${CurrencyFormatter.format(s.finalAmount)} • telat $daysLate hari',
        type: AppNotificationType.kasbonOverdue,
        createdAt: due,
        targetPayload: 'kasbon',
      ));
    } else {
      final daysRemaining = dueDay.difference(todayDate).inDays;
      if (daysRemaining <= prefs.kasbonRemindDaysBefore) {
        final whenText = daysRemaining == 0 ? 'hari ini' : '$daysRemaining hari lagi';
        items.add(AppNotificationItem(
          id: 'kasbon_due_${s.id}',
          title: 'Tempo: ${s.customerName ?? "Pelanggan"}',
          body: '${CurrencyFormatter.format(s.finalAmount)} • $whenText',
          type: AppNotificationType.kasbonDueSoon,
          createdAt: due,
          targetPayload: 'kasbon',
        ));
      }
    }
  }

  // 2. Stok Habis, Menipis & Lama Belum Terjual (deduplikasi per nama produk)
  for (final p in products) {
    final stockKey = p.name.trim().toLowerCase();
    if (!seenStockNames.add(stockKey)) continue;
    if (p.isOutOfStock) {
      items.add(AppNotificationItem(id: 'stock_empty_${p.id}', title: 'Stok Habis', body: '${p.name} (0 ${p.baseUnit})', type: AppNotificationType.stockEmpty, createdAt: p.updatedAt, targetPayload: 'stock'));
    } else if (p.isLowStock) {
      items.add(AppNotificationItem(id: 'stock_low_${p.id}', title: 'Stok Menipis', body: '${p.name} • sisa ${p.stockBase.toStringAsFixed(0)} ${p.baseUnit}', type: AppNotificationType.stockLow, createdAt: p.updatedAt, targetPayload: 'stock'));
    } else if (prefs.staleStockAlertEnabled && now.hour >= prefs.staleStockRemindHour && p.stockBase > 0) {
      final refDate = lastSoldByProduct[p.id] ?? p.updatedAt;
      final daysIdle = now.difference(refDate).inDays;
      if (daysIdle >= prefs.staleStockDays) {
        staleNames.add(p.name);
        items.add(AppNotificationItem(id: 'stock_stale_${p.id}', title: 'Stok Lama', body: '${p.name} • $daysIdle hari belum laku', type: AppNotificationType.stockLow, createdAt: refDate, targetPayload: 'stock'));
      }
    }
  }

  // 3. Pesanan Booking yang Siap Hari Ini / Mendekati Jam / Waktunya Kirim WA
  for (final h in heldOrders) {
    if (h.plannedDate != null) {
      final planTime = h.plannedDate!;
      final planDay = DateTime(planTime.year, planTime.month, planTime.day);
      final isSameDay = planDay.isAtSameMomentAs(todayDate);

      if (isSameDay) {
        final timeStr = DateFormat('HH:mm').format(planTime);
        final diffMinutes = planTime.difference(now).inMinutes;

        if (now.isAfter(planTime) && h.isWaPending) {
          items.add(AppNotificationItem(
            id: 'booking_alarm_${h.id}',
            title: 'Kirim WA: ${h.customerName}',
            body: 'Jadwal $timeStr tiba • ketuk untuk kirim',
            type: AppNotificationType.bookingReady,
            createdAt: planTime,
            targetPayload: 'booking',
          ));
        } else if (diffMinutes >= 0 && diffMinutes <= prefs.bookingRemindMinutesBefore) {
          items.add(AppNotificationItem(
            id: 'booking_soon_${h.id}',
            title: 'Booking $timeStr: ${h.customerName}',
            body: '$diffMinutes mnt lagi • ${CurrencyFormatter.format(h.finalAmount)}',
            type: AppNotificationType.bookingReady,
            createdAt: planTime,
            targetPayload: 'booking',
          ));
        } else if (planDay.isBefore(todayDate)) {
          items.add(AppNotificationItem(
            id: 'booking_late_${h.id}',
            title: 'Lewat Jadwal: ${h.customerName ?? "Pelanggan"}',
            body: '${h.totalItemCount} item • ${CurrencyFormatter.format(h.finalAmount)}',
            type: AppNotificationType.bookingReady,
            createdAt: planTime,
            targetPayload: 'booking',
          ));
        }
      }
    }
  }

  // 4. Pesanan Kulakan Masuk / Berjalan & Status Paket Tiba
  for (final ord in activeOrders) {
    items.add(AppNotificationItem(
      id: 'active_order_${ord.id}',
      title: 'Pesanan ${ord.isPreOrder ? "PO" : "OTW"}',
      body: '${ord.supplierName ?? ord.invoiceNumber} • ${CurrencyFormatter.format(ord.grandTotal)}',
      type: AppNotificationType.bookingReady,
      createdAt: ord.createdAt,
      targetPayload: 'incoming',
    ));
  }

  final recentCutoff = now.subtract(Duration(days: prefs.deliveryHistoryDays));
  for (final pur in purchaseState.purchases.take(15)) {
    final hasTracking = pur.trackingNumber != null && pur.trackingNumber!.trim().isNotEmpty;
    final isJtNote = pur.notes?.contains('J&T Cargo') ?? false;
    final eventTime = pur.updatedAt;
    if (pur.isReceived && (isJtNote || ((pur.isAutoReceived || hasTracking) && eventTime.isAfter(recentCutoff)))) {
      items.add(AppNotificationItem(
        id: 'jt_delivered_${pur.id}',
        title: 'Paket Tiba',
        body: '${pur.supplierName ?? pur.invoiceNumber} • stok masuk',
        type: AppNotificationType.bookingReady,
        createdAt: eventTime,
        targetPayload: 'incoming',
      ));
    }
  }

  // 5. Pengingat Tagihan Paylater (Dinamis sesuai pengaturan toko)
  final paylaterPurchases = purchaseState.purchases.where((p) => p.isPaylater && !p.isCancelled).toList();
  final currentDay = now.day;
  final isPaylaterBillingWindow = prefs.isPaylaterWindowActive(now);
  final isCurrentBillingSettled = settlementState.isSettled(now.year, now.month);

  if (paylaterPurchases.isNotEmpty && !isCurrentBillingSettled) {
    final totalBill = paylaterPurchases.fold<double>(0.0, (acc, p) => acc + p.grandTotal);
    final formattedNominal = CurrencyFormatter.format(totalBill);
    final plName = prefs.paylaterName;
    final dueDay = prefs.paylaterDueDay;

    items.add(AppNotificationItem(
      id: 'paylater_bill_${now.year}_${now.month}',
      title: 'Tagihan $plName: $formattedNominal',
      body: isPaylaterBillingWindow
          ? 'Jatuh tempo tgl $dueDay. Siapkan dana $formattedNominal.'
          : 'Total tagihan belanja $formattedNominal (Jatuh tempo tgl $dueDay).',
      type: AppNotificationType.paylaterBill,
      createdAt: now,
      targetPayload: 'paylater',
    ));

    if (isPaylaterBillingWindow && prefs.pushPaylaterEnabled) {
      final notifId = now.year * 10000 + now.month * 100 + currentDay;
      if (now.hour >= prefs.paylaterRemindHour) {
        LocalPushNotificationService.instance.showPaylaterNotification(
          id: notifId,
          title: 'Tagihan $plName: $formattedNominal',
          body: 'Jatuh tempo tgl $dueDay. Segera lunasi $formattedNominal.',
          payload: 'paylater',
        );
      }
    }
  } else if (isCurrentBillingSettled) {
    // Jika sudah lunas, bersihkan notifikasi status bar hari ini jika ada
    final notifId = now.year * 10000 + now.month * 100 + currentDay;
    LocalPushNotificationService.instance.cancel(notifId);
  }

  final staleNotifId = 880001;
  if (prefs.staleStockAlertEnabled && now.hour >= prefs.staleStockRemindHour && staleNames.isNotEmpty) {
    final preview = staleNames.take(3).join(', ');
    final suffix = staleNames.length > 3 ? ' +${staleNames.length - 3}' : '';
    LocalPushNotificationService.instance.showStaleStockNotification(
      id: staleNotifId,
      title: '${staleNames.length} Stok Lama',
      body: '$preview$suffix • ≥${prefs.staleStockDays} hari',
      payload: 'stock',
    );
  } else if (!prefs.staleStockAlertEnabled || staleNames.isEmpty) {
    LocalPushNotificationService.instance.cancel(staleNotifId);
  }

  for (final r in pendingReturns) {
    final daysLeft = r.shipDaysRemaining;
    final shipHint = (r.isGoodsReturn && daysLeft != null)
        ? (daysLeft >= 0 ? ' • kirim $daysLeft hr lagi' : ' • lewat batas kirim')
        : '';
    items.add(AppNotificationItem(
      id: 'return_${r.id}',
      title: 'Retur: ${r.invoiceNumber}',
      body: '${r.returnType.label} • ${CurrencyFormatter.format(r.refundAmount)} (${r.status.label})$shipHint',
      type: AppNotificationType.purchaseRefund,
      createdAt: r.createdAt,
      targetPayload: 'refund',
    ));
  }

  final seenIds = <String>{};
  final unique = items.where((n) => seenIds.add(n.id)).toList();
  unique.sort((a, b) => _priorityScore(b.type).compareTo(_priorityScore(a.type)));
  return unique;
});

int _priorityScore(AppNotificationType type) {
  switch (type) {
    case AppNotificationType.kasbonOverdue: return 100;
    case AppNotificationType.bookingReady: return 90;
    case AppNotificationType.paylaterBill: return 85;
    case AppNotificationType.stockEmpty: return 80;
    case AppNotificationType.purchaseRefund: return 70;
    case AppNotificationType.kasbonDueSoon: return 60;
    case AppNotificationType.stockLow: return 40;
    case AppNotificationType.generalInfo: return 20;
  }
}

class ReadNotificationIdsNotifier extends StateNotifier<Set<String>> {
  ReadNotificationIdsNotifier() : super({}) {
    _load();
  }

  Future<File> _getFile() async {
    final docsDir = await getApplicationDocumentsDirectory();
    return File(p.join(docsDir.path, 'tokona_read_notifications.json'));
  }

  Future<void> _load() async {
    try {
      final file = await _getFile();
      if (await file.exists()) {
        state = (jsonDecode(await file.readAsString()) as List).map((e) => e.toString()).toSet();
      }
    } catch (_) {}
  }

  Future<void> markAsRead(String id) async { if (state.contains(id)) return; state = {...state, id}; _save(); }
  Future<void> markAllAsRead(Iterable<String> ids) async { state = {...state, ...ids}; _save(); }

  Future<void> _save() async {
    try { await (await _getFile()).writeAsString(jsonEncode(state.toList())); } catch (_) {}
  }
}

final readNotificationIdsProvider = StateNotifierProvider<ReadNotificationIdsNotifier, Set<String>>((ref) => ReadNotificationIdsNotifier());

final unreadNotificationCountProvider = Provider<int>((ref) {
  final notifs = ref.watch(notificationListProvider);
  final readIds = ref.watch(readNotificationIdsProvider);
  return notifs.where((n) => !readIds.contains(n.id)).length;
});
