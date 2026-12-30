import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/pos/domain/models/sale_history_state.dart';
import 'package:tokona/features/pos/presentation/controllers/sale_history_controller.dart';
import 'package:tokona/features/pos/presentation/widgets/sale_detail_sheet.dart';
import 'package:tokona/features/pos/presentation/widgets/sale_history_card.dart';
import 'package:tokona/features/pos/presentation/widgets/sales_history_filter_sheet.dart';
import 'package:tokona/features/pos/presentation/widgets/sales_history_kpi_card.dart';

class SalesHistorySheet extends ConsumerStatefulWidget {
  const SalesHistorySheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SalesHistorySheet(),
    );
  }

  @override
  ConsumerState<SalesHistorySheet> createState() => _SalesHistorySheetState();
}

class _SalesHistorySheetState extends ConsumerState<SalesHistorySheet> {
  final _searchController = TextEditingController();
  bool _isSearchVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final storeId = ref.read(authProvider).currentStore?.id;
      if (storeId != null) ref.read(saleHistoryControllerProvider.notifier).loadSales(storeId);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickCustomDates(String storeId) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null && mounted) {
      ref.read(saleHistoryControllerProvider.notifier).setDateFilter(
            SaleDateFilter.custom,
            storeId,
            customStart: picked.start,
            customEnd: picked.end,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final store = ref.watch(authProvider).currentStore;
    final state = ref.watch(saleHistoryControllerProvider);
    final notifier = ref.read(saleHistoryControllerProvider.notifier);
    final hasActiveFilter = state.dateFilter != SaleDateFilter.today || state.paymentMethodFilter != 'ALL';
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final mq = MediaQuery.of(context);
    final bottomInset = mq.viewInsets.bottom;

    ref.listen(saleHistoryControllerProvider, (prev, next) {
      if (next.errorMessage != null && next.errorMessage != prev?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
      if (next.successMessage != null && next.successMessage != prev?.successMessage) {
        AppToast.showSuccess(context, next.successMessage!);
      }
    });

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          constraints: BoxConstraints(maxHeight: (mq.size.height - bottomInset) * 0.92),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2))),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Riwayat Penjualan', style: AppTypography.headingSmall.copyWith(fontSize: 16.5, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text(
                          '${state.sales.length} nota • ${state.dateFilter.label}',
                          style: TextStyle(fontSize: 11, color: context.textSub),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  _headerIconBtn(
                    context,
                    icon: _isSearchVisible ? Icons.search_off_rounded : Icons.search_rounded,
                    active: _isSearchVisible,
                    tooltip: 'Cari Nota',
                    onTap: () {
                      setState(() {
                        _isSearchVisible = !_isSearchVisible;
                        if (!_isSearchVisible && _searchController.text.isNotEmpty) {
                          _searchController.clear();
                          if (store?.id != null) notifier.setSearchQuery('', store!.id);
                        }
                      });
                    },
                  ),
                  const SizedBox(width: 6),
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _headerIconBtn(
                        context,
                        icon: Icons.tune_rounded,
                        active: hasActiveFilter,
                        tooltip: 'Filter',
                        onTap: () => SalesHistoryFilterSheet.show(
                          context,
                          state: state,
                          onDateFilterChanged: (f) {
                            if (store != null) notifier.setDateFilter(f, store.id);
                          },
                          onPickCustomDates: () {
                            if (store != null) _pickCustomDates(store.id);
                          },
                          onPaymentMethodChanged: (m) {
                            if (store != null) notifier.setPaymentMethodFilter(m, store.id);
                          },
                          onResetFilter: () {
                            if (store != null) {
                              notifier.setDateFilter(SaleDateFilter.today, store.id);
                              notifier.setPaymentMethodFilter('ALL', store.id);
                            }
                          },
                        ),
                      ),
                      if (hasActiveFilter)
                        Positioned(
                          top: -2,
                          right: -2,
                          child: Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(color: const Color(0xFFF59E0B), shape: BoxShape.circle, border: Border.all(color: context.surfaceColor, width: 1.5)),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 6),
                  _headerIconBtn(context, icon: Icons.close_rounded, active: false, tooltip: 'Tutup', onTap: () => Navigator.of(context).pop()),
                ],
              ),
              if (_isSearchVisible) ...[const SizedBox(height: 10), _buildSearchBar(store?.id, notifier)],
              const SizedBox(height: 10),
              SalesHistoryKpiCard(state: state),
              const SizedBox(height: 12),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    if (store != null) await notifier.loadSales(store.id);
                  },
                  child: state.isLoading && state.sales.isEmpty
                      ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                      : state.sales.isEmpty
                          ? _buildEmptyState()
                          : ListView.builder(
                              itemCount: state.sales.length,
                              itemBuilder: (context, index) {
                                final sale = state.sales[index];
                                return SaleHistoryCard(sale: sale, onTap: () => SaleDetailSheet.show(context, sale));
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

  Widget _headerIconBtn(BuildContext context, {required IconData icon, required bool active, required String tooltip, required VoidCallback onTap}) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    return Material(
      color: active ? AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.10) : context.subtleBg,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(width: 36, height: 36, child: Icon(icon, size: 18, color: active ? accent : context.textMain)),
        ),
      ),
    );
  }

  Widget _buildSearchBar(String? storeId, SaleHistoryController notifier) {
    final isDark = context.isDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: (isDark ? const Color(0xFF2DD4BF) : AppColors.primary).withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 18, color: isDark ? const Color(0xFF2DD4BF) : AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              autofocus: true,
              style: TextStyle(fontSize: 12.5, color: context.textMain),
              onChanged: (val) {
                if (storeId != null) notifier.setSearchQuery(val, storeId);
              },
              decoration: InputDecoration(
                hintText: 'Cari nomor nota atau nama pelanggan...',
                hintStyle: TextStyle(fontSize: 12.5, color: context.textSub),
                filled: false,
                fillColor: Colors.transparent,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 9),
              ),
            ),
          ),
          if (_searchController.text.isNotEmpty)
            InkWell(
              onTap: () {
                _searchController.clear();
                if (storeId != null) notifier.setSearchQuery('', storeId);
              },
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 15, color: context.textSub),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.receipt_long_outlined, size: 42, color: context.textSub.withValues(alpha: 0.7)),
              const SizedBox(height: 8),
              Text('Belum ada transaksi', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: context.textMain)),
              const SizedBox(height: 4),
              Text('Coba ubah kata kunci atau filter di kanan atas', style: TextStyle(fontSize: 11.5, color: context.textSub), textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}
