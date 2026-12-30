import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/settings/data/services/bluetooth_printer_service.dart';
import 'package:tokona/features/settings/presentation/controllers/app_preferences_controller.dart';
import 'package:tokona/features/product/domain/models/device_procurement_history_item.dart';
import 'package:tokona/features/product/domain/models/in_transit_device_item.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/product/presentation/widgets/product_device_history_sheet.dart';
import 'package:tokona/features/purchase/data/repositories/purchase_repository.dart';
import 'package:tokona/features/purchase/presentation/controllers/active_orders_controller.dart';

class ProductDetailInventoryInfoCard extends ConsumerStatefulWidget {
  final ProductModel product;

  const ProductDetailInventoryInfoCard({super.key, required this.product});

  @override
  ConsumerState<ProductDetailInventoryInfoCard> createState() => _ProductDetailInventoryInfoCardState();
}

class _ProductDetailInventoryInfoCardState extends ConsumerState<ProductDetailInventoryInfoCard> {
  Map<String, double> _deviceBreakdown = {};

  @override
  void initState() {
    super.initState();
    _loadDeviceBreakdown();
  }

  Future<void> _loadDeviceBreakdown() async {
    try {
      final data = await ref.read(purchaseRepositoryProvider).getProductDeviceBreakdown(widget.product.id);
      if (mounted) setState(() => _deviceBreakdown = data);
    } catch (_) {}
  }

  void _copyToClipboard(BuildContext context, String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.lightImpact();
    AppToast.showSuccess(context, '$label disalin');
  }

  Future<void> _printPriceLabel(BuildContext context, String sku) async {
    final p = widget.product;
    final prefs = ref.read(appPreferencesProvider);
    final width = prefs.printerColumnWidth >= 40 ? 40 : 32;
    final sep = '-' * width;
    final labelText = [p.name.toUpperCase(), sep, 'HARGA: ${CurrencyFormatter.format(p.baseSellingPrice)} / ${p.baseUnit}', 'SKU  : $sku', sep].join('\n');
    final printer = await BluetoothPrinterService.getSavedPrinter();
    if (!context.mounted) return;
    if (printer == null) {
      Clipboard.setData(ClipboardData(text: labelText));
      AppToast.showWarning(context, 'Printer belum dipilih • teks label disalin');
      return;
    }
    final res = await BluetoothPrinterService.printEscPos(address: printer.address, text: labelText, feedLines: 2, autoCut: prefs.printerAutoCut);
    if (!context.mounted) return;
    if (res.ok) {
      AppToast.showSuccess(context, 'Label harga dicetak ke ${printer.name}');
    } else {
      AppToast.showError(context, res.message);
    }
  }

  void _showQrZoom(BuildContext context, String sku) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.surfaceColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(widget.product.name, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: context.textMain), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: QrImageView(data: sku, version: QrVersions.auto, size: 190, backgroundColor: Colors.white),
            ),
            const SizedBox(height: 10),
            Text(sku, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, fontFamily: 'monospace', color: context.textMain, letterSpacing: 1.0)),
            const SizedBox(height: 2),
            Text('Arahkan scanner kasir ke kode ini', style: TextStyle(fontSize: 11, color: context.textSub)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
          OutlinedButton.icon(
            onPressed: () { Navigator.pop(ctx); _printPriceLabel(context, sku); },
            icon: const Icon(Icons.print_outlined, size: 15),
            label: const Text('Cetak Label'),
          ),
          ElevatedButton.icon(
            onPressed: () { _copyToClipboard(context, sku, 'SKU'); Navigator.pop(ctx); },
            icon: const Icon(Icons.copy_rounded, size: 15),
            label: const Text('Salin SKU'),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final dateFormat = DateFormat('dd MMM yyyy, HH:mm');
    final dateOnlyFormat = DateFormat('dd MMMM yyyy');
    final product = widget.product;
    final sku = product.sku?.trim() ?? '';
    final activeOrders = ref.watch(activeOrdersProvider);
    final inTransitList = InTransitDeviceItem.fromActiveOrders(activeOrders, product.id);

    return Container(
      decoration: BoxDecoration(color: context.surfaceColor, borderRadius: BorderRadius.circular(18), border: Border.all(color: border, width: 0.9)),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: const Color(0xFF6366F1).withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(8)),
              child: Icon(Icons.qr_code_2_rounded, size: 16, color: isDark ? const Color(0xFFA5B4FC) : const Color(0xFF6366F1)),
            ),
            const SizedBox(width: 8),
            Text('Inventaris & Kode Scan', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: context.textMain)),
          ]),
          if (sku.isNotEmpty) ...[
            const SizedBox(height: 12),
            InkWell(
              onTap: () => _showQrZoom(context, sku),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)),
                      child: QrImageView(data: sku, version: QrVersions.auto, size: 52, backgroundColor: Colors.white, padding: EdgeInsets.zero),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SKU / Kode Scan', style: TextStyle(fontSize: 10, color: context.textSub, fontWeight: FontWeight.w600)),
                          Text(sku, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, fontFamily: 'monospace', color: context.textMain, letterSpacing: 0.6), maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text('Tap untuk perbesar & scan', style: TextStyle(fontSize: 10, color: accent, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.copy_rounded, size: 17, color: accent),
                      tooltip: 'Salin SKU',
                      onPressed: () => _copyToClipboard(context, sku, 'SKU'),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _row(context, Icons.inventory_2_outlined, 'Stok Tersedia', '${product.stockBase.toStringAsFixed(0)} ${product.baseUnit}', badge: _stockBadge(isDark)),
          Divider(height: 16, color: border),
          _row(context, Icons.warning_amber_rounded, 'Minimum Stok', '${product.minStockAlert.toStringAsFixed(0)} ${product.baseUnit}'),
          Divider(height: 16, color: border),
          _row(context, Icons.category_outlined, 'Kategori', product.category ?? 'Umum'),
          Divider(height: 16, color: border),
          _row(context, Icons.widgets_outlined, 'Tipe Produk', product.productType),
          if (product.deviceTags.isNotEmpty || _deviceBreakdown.isNotEmpty || inTransitList.isNotEmpty) ...[
            Divider(height: 16, color: border),
            _buildDeviceBreakdownCard(context, _deviceBreakdown, inTransitList, border, accent),
          ],
          if (product.expiredAt != null) ...[
            Divider(height: 16, color: border),
            _row(context, Icons.event_outlined, 'Kadaluwarsa', dateOnlyFormat.format(product.expiredAt!), badge: _expiredBadge(isDark)),
          ],
          Divider(height: 16, color: border),
          _row(context, Icons.calendar_today_rounded, 'Ditambahkan', dateFormat.format(product.createdAt)),
          Divider(height: 16, color: border),
          _row(context, Icons.update_rounded, 'Diperbarui', dateFormat.format(product.updatedAt)),
        ],
      ),
    );
  }

  Widget _buildDeviceBreakdownCard(BuildContext context, Map<String, double> breakdown, List<InTransitDeviceItem> inTransitList, Color border, Color accent) {
    final isDark = context.isDark;
    final entries = breakdown.entries.toList();
    final physicalQty = entries.fold<double>(0.0, (acc, e) => acc + e.value);
    final inTransitQty = inTransitList.fold<double>(0.0, (acc, i) => acc + i.quantity);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(11), border: Border.all(color: border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Stok per Device', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.textMain)),
              InkWell(
                onTap: () async {
                  final purchases = await ref.read(purchaseRepositoryProvider).getPurchasesByProduct(widget.product.id);
                  final historyItems = DeviceProcurementHistoryItem.fromPurchases(purchases, widget.product.id);
                  if (context.mounted) {
                    ProductDeviceHistorySheet.show(context, productName: widget.product.name, baseUnit: widget.product.baseUnit, items: historyItems);
                  }
                },
                borderRadius: BorderRadius.circular(6),
                child: Row(children: [
                  Text('Riwayat', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: accent)),
                  Icon(Icons.chevron_right_rounded, size: 13, color: accent),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text('Fisik: ${physicalQty.toInt()} • OTW: ${inTransitQty.toInt()}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: accent)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 5,
            runSpacing: 4,
            children: [
              ...entries.map((e) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                    decoration: BoxDecoration(color: context.surfaceColor, borderRadius: BorderRadius.circular(6), border: Border.all(color: border)),
                    child: Text('${e.key}: ${e.value.toInt()} ${widget.product.baseUnit}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: context.textMain)),
                  )),
              ...inTransitList.map((i) => Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                    decoration: BoxDecoration(color: const Color(0xFFD97706).withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(6)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.local_shipping_rounded, size: 10, color: isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706)),
                      const SizedBox(width: 3),
                      Flexible(child: Text('${i.deviceTag}: ${i.quantity.toInt()} (${i.statusLabel})', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309)), maxLines: 1, overflow: TextOverflow.ellipsis)),
                    ]),
                  )),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, IconData icon, String label, String value, {Widget? badge}) => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 15, color: context.textSub),
          const SizedBox(width: 8),
          Text(label, style: TextStyle(fontSize: 11.5, color: context.textSub)),
          const SizedBox(width: 8),
          Expanded(
            child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              if (badge != null) ...[badge, const SizedBox(width: 6)],
              Flexible(child: Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain), textAlign: TextAlign.end, maxLines: 2, overflow: TextOverflow.ellipsis)),
            ]),
          ),
        ],
      );

  Widget _stockBadge(bool isDark) {
    final stock = widget.product.stockBase;
    if (stock <= 0) return _pill('Habis', AppColors.error, isDark);
    if (widget.product.isLowStock) return _pill('Menipis', const Color(0xFFD97706), isDark);
    return _pill('Aman', AppColors.success, isDark);
  }

  Widget _expiredBadge(bool isDark) {
    if (widget.product.isExpired) return _pill('Expired', AppColors.error, isDark);
    if (widget.product.isExpiringSoon) return _pill('Segera Exp', const Color(0xFFD97706), isDark);
    return const SizedBox.shrink();
  }

  Widget _pill(String label, Color color, bool isDark) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(color: color.withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(6)),
        child: Text(label, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: isDark ? Color.lerp(color, Colors.white, 0.24)! : color)),
      );
}
