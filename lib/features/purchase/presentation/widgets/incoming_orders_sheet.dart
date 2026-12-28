import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_dialog.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/purchase/domain/dtos/create_purchase_item_dto.dart';
import 'package:tokona/features/purchase/domain/models/purchase_model.dart';
import 'package:tokona/features/purchase/presentation/controllers/active_orders_controller.dart';
import 'package:tokona/features/purchase/presentation/controllers/purchase_controller.dart';
import 'package:tokona/features/purchase/presentation/widgets/incoming_order_card.dart';
import 'package:tokona/features/purchase/presentation/widgets/incoming_orders_filter_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/incoming_orders_header.dart';
import 'package:tokona/features/purchase/presentation/widgets/input_tracking_number_dialog.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_filter_pill_bar.dart';
import 'package:tokona/features/purchase/presentation/widgets/refund_monitor_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/shopee_notification_sync_bar.dart';

class IncomingOrdersSheet extends ConsumerStatefulWidget {
  const IncomingOrdersSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const IncomingOrdersSheet(),
    );
  }

  @override
  ConsumerState<IncomingOrdersSheet> createState() => _IncomingOrdersSheetState();
}

class _IncomingOrdersSheetState extends ConsumerState<IncomingOrdersSheet> {
  final _searchController = TextEditingController();
  bool _isLoading = false;
  bool _isSearchVisible = false;
  String _statusFilter = 'ALL';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadOrders);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOrders() async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    setState(() => _isLoading = true);
    await ref.read(activeOrdersProvider.notifier).loadOrders(storeId);
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _handleConfirmArrival(PurchaseModel p) async {
    final ok = await AppDialog.showConfirmation(
      context,
      title: 'Konfirmasi Barang Tiba',
      message: 'Apakah paket fisik nota ${p.invoiceNumber} sudah tiba? Stok otomatis bertambah.',
      confirmText: 'Ya, Terima Barang',
      icon: Icons.inventory_2_outlined,
    );
    if (ok == true && mounted) {
      final sId = ref.read(authProvider).currentStore?.id;
      if (sId != null) await ref.read(activeOrdersProvider.notifier).confirmReceived(p.id, sId);
      if (mounted) AppToast.showSuccess(context, 'Stok barang berhasil ditambahkan');
    }
  }

  Future<void> _handleCancel(PurchaseModel p) async {
    final ok = await AppDialog.showConfirmation(
      context,
      title: 'Batalkan Pesanan',
      message: 'Penjual membatalkan pesanan? Dana ${CurrencyFormatter.format(p.grandTotal)} dialihkan ke refund.',
      confirmText: 'Ya, Batalkan',
      isDestructive: true,
      icon: Icons.cancel_outlined,
    );
    if (ok == true && mounted) {
      final sId = ref.read(authProvider).currentStore?.id;
      if (sId != null) await ref.read(activeOrdersProvider.notifier).cancelOrder(p.id, sId);
      if (mounted) AppToast.showWarning(context, 'Pesanan dibatalkan');
    }
  }

  Future<void> _handleMarkShipped(PurchaseModel p) async {
    final resi = await InputTrackingNumberDialog.show(
      context,
      currentResi: p.trackingNumber,
      invoiceNumber: p.invoiceNumber,
      supplierName: p.supplierName,
    );
    if (resi != null && mounted) {
      final sId = ref.read(authProvider).currentStore?.id;
      if (sId != null) {
        final tracking = resi.trim().isNotEmpty ? resi.trim() : null;
        await ref.read(activeOrdersProvider.notifier).markAsShipped(p.id, sId, trackingNumber: tracking);
        if (mounted) {
          AppToast.showSuccess(
            context,
            tracking != null ? 'Pesanan dikirim • Resi: $tracking' : 'Status diubah ke Dalam Pengiriman',
          );
        }
      }
    }
  }

  Future<void> _handleEditTracking(PurchaseModel p) async {
    String? nextDeviceTag;
    final resi = await InputTrackingNumberDialog.show(
      context,
      currentResi: p.trackingNumber,
      invoiceNumber: p.invoiceNumber,
      supplierName: p.supplierName,
      isUpdateOnly: true,
      currentDeviceTag: p.deviceTag,
      onDeviceTagChanged: (d) => nextDeviceTag = d,
    );
    if (resi != null && mounted) {
      final sId = ref.read(authProvider).currentStore?.id;
      if (sId != null) {
        if (nextDeviceTag != null && nextDeviceTag != p.deviceTag) {
          await ref.read(purchaseControllerProvider.notifier).updatePurchaseItemsAndDetails(
            purchaseId: p.id,
            invoiceNumber: p.invoiceNumber,
            supplierName: p.supplierName,
            notes: p.notes,
            deviceTag: nextDeviceTag,
            newItems: p.items.map((it) => CreatePurchaseItemDto(productId: it.productId, productName: it.productName ?? 'Produk', unitId: it.unitId, unitName: it.unitName, quantity: it.quantity, conversionFactor: it.conversionFactor, unitCost: it.unitCost)).toList(),
            storeId: sId,
          );
        }
        await ref.read(activeOrdersProvider.notifier).updateTrackingNumber(p.id, sId, resi.trim());
        if (mounted) AppToast.showSuccess(context, 'No. resi berhasil diperbarui');
      }
    }
  }

  void _showFilterSheet() {
    IncomingOrdersFilterSheet.show(
      context,
      currentFilter: _statusFilter,
      onSelectFilter: (val) => setState(() => _statusFilter = val),
    );
  }

  List<PurchaseModel> _getFilteredOrders(List<PurchaseModel> orders) {
    return orders.where((p) {
      final hasTracking = p.trackingNumber != null && p.trackingNumber!.trim().isNotEmpty;
      if (_statusFilter == 'PO' && !p.isPreOrder) return false;
      if (_statusFilter == 'SHIPPING' && !p.isShipping) return false;
      if (_statusFilter == 'HAS_RESI' && !hasTracking) return false;
      if (_statusFilter == 'NO_RESI' && hasTracking) return false;
      if (_searchQuery.isNotEmpty) {
        final matchInv = p.invoiceNumber.toLowerCase().contains(_searchQuery);
        final matchSup = p.supplierName?.toLowerCase().contains(_searchQuery) ?? false;
        final matchItem = p.items.any((i) => (i.productName ?? '').toLowerCase().contains(_searchQuery));
        final matchTracking = p.trackingNumber?.toLowerCase().contains(_searchQuery) ?? false;
        if (!matchInv && !matchSup && !matchItem && !matchTracking) return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final activeOrders = ref.watch(activeOrdersProvider);
    final filtered = _getFilteredOrders(activeOrders);
    final isDark = context.isDark;
    final borderColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final mq = MediaQuery.of(context);
    final bottomInset = mq.viewInsets.bottom;
    final totalValue = filtered.fold<double>(0, (s, p) => s + p.grandTotal);
    final poCount = filtered.where((p) => p.isPreOrder).length;
    final shipCount = filtered.where((p) => p.isShipping).length;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          constraints: BoxConstraints(maxHeight: (mq.size.height - bottomInset) * 0.92),
          child: Column(
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: borderColor, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 12),
              IncomingOrdersHeader(
                count: filtered.length,
                isSearchVisible: _isSearchVisible,
                hasActiveFilter: _statusFilter != 'ALL',
                onToggleSearch: () => setState(() {
                  _isSearchVisible = !_isSearchVisible;
                  if (!_isSearchVisible) { _searchController.clear(); _searchQuery = ''; }
                }),
                onOpenFilter: _showFilterSheet,
                onOpenRefund: () { Navigator.of(context).pop(); RefundMonitorSheet.show(context); },
                onClose: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 10),
              IncomingOrdersSummaryStrip(totalValue: totalValue, poCount: poCount, shipCount: shipCount),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: _isSearchVisible
                    ? Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Container(
                          decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.primary.withValues(alpha: 0.45))),
                          child: TextField(
                            controller: _searchController,
                            autofocus: true,
                            style: TextStyle(fontSize: 12.5, color: context.textMain, fontWeight: FontWeight.w600),
                            decoration: InputDecoration(
                              hintText: 'Cari no. resi, faktur, toko, barang...',
                              hintStyle: TextStyle(fontSize: 12, color: context.textSub, fontWeight: FontWeight.normal),
                              prefixIcon: Icon(Icons.search_rounded, size: 18, color: context.textSub),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(icon: Icon(Icons.close_rounded, size: 16, color: context.textSub), onPressed: () { _searchController.clear(); setState(() => _searchQuery = ''); })
                                  : null,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 8),
              PurchaseFilterPillBar(
                items: const [('ALL', 'Semua'), ('HAS_RESI', 'Ada Resi'), ('NO_RESI', 'Tanpa Resi'), ('PO', 'PO'), ('SHIPPING', 'Pengiriman')],
                selectedKey: _statusFilter,
                onSelected: (v) => setState(() => _statusFilter = v),
              ),
              const SizedBox(height: 8),
              const ShopeeNotificationSyncBar(),
              Expanded(
                child: _isLoading && filtered.isEmpty
                    ? const Center(child: CircularProgressIndicator())
                    : filtered.isEmpty
                        ? _buildEmptyState()
                        : ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (ctx, idx) {
                              final item = filtered[idx];
                              return IncomingOrderCard(
                                purchase: item,
                                onConfirmArrival: () => _handleConfirmArrival(item),
                                onCancel: () => _handleCancel(item),
                                onMarkShipped: item.isPreOrder ? () => _handleMarkShipped(item) : null,
                                onEditTracking: item.isShipping ? () => _handleEditTracking(item) : null,
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inventory_rounded, size: 40, color: AppColors.textMuted),
          const SizedBox(height: 8),
          Text('Tidak Ada Pesanan Berjalan', style: AppTypography.labelMedium),
          const SizedBox(height: 2),
          Text('Semua pesanan masuk telah selesai diterima', style: AppTypography.bodySmall),
        ],
      ),
    );
  }
}
