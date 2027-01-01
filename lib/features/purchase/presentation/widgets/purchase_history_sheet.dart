import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/purchase/domain/models/purchase_model.dart';
import 'package:tokona/features/purchase/presentation/controllers/purchase_controller.dart';
import 'package:tokona/features/purchase/presentation/widgets/add_purchase_bottom_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_detail_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_filter_pill_bar.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_history_card.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_history_header.dart';

class PurchaseHistorySheet extends ConsumerStatefulWidget {
  const PurchaseHistorySheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const PurchaseHistorySheet(),
    );
  }

  @override
  ConsumerState<PurchaseHistorySheet> createState() => _PurchaseHistorySheetState();
}

class _PurchaseHistorySheetState extends ConsumerState<PurchaseHistorySheet> {
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchVisible = false;
  String _selectedFilter = 'Semua';
  String _searchQuery = '';

  static const _filterItems = [
    ('Semua', 'Semua'),
    ('Ada Resi', 'Ada Resi'),
    ('Tanpa Resi', 'Tanpa Resi'),
    ('Diterima', 'Diterima'),
    ('PO Berjalan', 'PO Berjalan'),
    ('Online', 'Online'),
    ('Dibatalkan', 'Dibatalkan'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _loadData() {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId != null) {
      ref.read(purchaseControllerProvider.notifier).loadPurchases(storeId);
    }
  }

  List<PurchaseModel> _getFilteredPurchases(List<PurchaseModel> list) {
    return list.where((p) {
      final hasTracking = p.trackingNumber != null && p.trackingNumber!.trim().isNotEmpty;
      final matchesSearch = _searchQuery.isEmpty ||
          p.invoiceNumber.toLowerCase().contains(_searchQuery) ||
          (p.supplierName?.toLowerCase().contains(_searchQuery) ?? false) ||
          (p.trackingNumber?.toLowerCase().contains(_searchQuery) ?? false) ||
          (p.deviceTag?.toLowerCase().contains(_searchQuery) ?? false) ||
          p.items.any((i) => (i.productName ?? '').toLowerCase().contains(_searchQuery));

      if (!matchesSearch) return false;
      switch (_selectedFilter) {
        case 'Diterima':
          return p.status == 'received';
        case 'PO Berjalan':
          return p.isPreOrder || p.isShipping;
        case 'Ada Resi':
          return hasTracking;
        case 'Tanpa Resi':
          return !hasTracking;
        case 'Online':
          return p.isOnline;
        case 'Dibatalkan':
          return p.isCancelled;
        default:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final purchaseState = ref.watch(purchaseControllerProvider);
    final filteredList = _getFilteredPurchases(purchaseState.purchases);
    final isDark = context.isDark;
    final mq = MediaQuery.of(context);
    final bottomInset = mq.viewInsets.bottom;

    final totalSpend = filteredList.where((p) => !p.isCancelled).fold<double>(0, (s, p) => s + p.grandTotal);
    final trackedCount = filteredList.where((p) => (p.trackingNumber ?? '').trim().isNotEmpty).length;
    final activeCount = filteredList.where((p) => p.isPreOrder || p.isShipping).length;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          constraints: BoxConstraints(maxHeight: (mq.size.height - bottomInset) * 0.92),
          child: Column(
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: isDark ? const Color(0xFF475569) : AppColors.border, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 12),
              PurchaseHistoryHeader(
                count: filteredList.length,
                isSearchVisible: _isSearchVisible,
                onToggleSearch: () => setState(() {
                  _isSearchVisible = !_isSearchVisible;
                  if (!_isSearchVisible && _searchQuery.isNotEmpty) {
                    _searchController.clear();
                    _searchQuery = '';
                  }
                }),
                onAddPurchase: () {
                  Navigator.of(context).pop();
                  AddPurchaseBottomSheet.show(context);
                },
                onClose: () => Navigator.of(context).pop(),
              ),
              const SizedBox(height: 12),
              PurchaseHistorySummaryStrip(
                totalSpend: totalSpend,
                trackedCount: trackedCount,
                activeCount: activeCount,
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                child: _isSearchVisible ? Padding(padding: const EdgeInsets.only(top: 10), child: _buildSearchBar()) : const SizedBox.shrink(),
              ),
              const SizedBox(height: 10),
              PurchaseFilterPillBar(
                items: _filterItems,
                selectedKey: _selectedFilter,
                onSelected: (key) => setState(() => _selectedFilter = key),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () async => _loadData(),
                  color: AppColors.primary,
                  child: purchaseState.isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : filteredList.isEmpty
                          ? _buildEmptyState()
                          : ListView.separated(
                              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                              itemCount: filteredList.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final purchase = filteredList[index];
                                return PurchaseHistoryCard(
                                  purchase: purchase,
                                  onTap: () => PurchaseDetailSheet.show(context, purchase),
                                );
                              },
                            ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.45)),
      ),
      child: TextField(
        controller: _searchController,
        autofocus: true,
        style: TextStyle(fontSize: 13, color: context.textMain, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          hintText: 'Cari no. resi, faktur, toko, atau barang...',
          hintStyle: TextStyle(fontSize: 12.5, color: context.textSub, fontWeight: FontWeight.normal),
          prefixIcon: Icon(Icons.search_rounded, size: 19, color: context.textSub),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.close_rounded, size: 16, color: context.textSub),
                  onPressed: () { _searchController.clear(); setState(() => _searchQuery = ''); },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 11),
        ),
        onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: context.subtleBg, shape: BoxShape.circle),
              child: Icon(Icons.receipt_long_outlined, size: 36, color: context.textSub),
            ),
            const SizedBox(height: 12),
            Text('Belum Ada Data Pembelian', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: context.textMain)),
            const SizedBox(height: 4),
            Text('Transaksi belanja stok yang dicatat akan muncul di daftar ini.', style: TextStyle(fontSize: 12, color: context.textSub), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () { Navigator.of(context).pop(); AddPurchaseBottomSheet.show(context); },
              icon: const Icon(Icons.add_shopping_cart_rounded, size: 16),
              label: const Text('Catat Belanja Baru', style: TextStyle(fontWeight: FontWeight.w700)),
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            ),
          ],
        ),
      ),
    );
  }
}
