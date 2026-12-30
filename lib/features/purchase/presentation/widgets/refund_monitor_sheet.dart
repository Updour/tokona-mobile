import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_dialog.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/payment/presentation/controllers/payment_account_controller.dart';
import 'package:tokona/features/purchase/data/repositories/purchase_repository.dart';
import 'package:tokona/features/purchase/domain/models/purchase_model.dart';
import 'package:tokona/features/purchase/presentation/widgets/refund_item_card.dart';
import 'package:tokona/features/purchase/presentation/widgets/refund_summary_banner.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';

class RefundMonitorSheet extends ConsumerStatefulWidget {
  const RefundMonitorSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const RefundMonitorSheet(),
      );

  @override
  ConsumerState<RefundMonitorSheet> createState() => _RefundMonitorSheetState();
}

class _RefundMonitorSheetState extends ConsumerState<RefundMonitorSheet> {
  int _selectedTab = 0;
  List<PurchaseModel> _pendingRefunds = [];
  List<PurchaseModel> _completedRefunds = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRefunds();
  }

  Future<void> _loadRefunds() async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    setState(() => _isLoading = true);
    final repo = ref.read(purchaseRepositoryProvider);
    final results = await Future.wait([repo.getPendingRefunds(storeId), repo.getCompletedRefunds(storeId)]);
    if (!mounted) return;
    setState(() {
      _pendingRefunds = results[0];
      _completedRefunds = results[1];
      _isLoading = false;
    });
  }

  Future<void> _handleConfirmRefund(PurchaseModel purchase) async {
    final confirmed = await AppDialog.showConfirmation(
      context,
      title: 'Tandai Dana Sudah Masuk',
      message: 'Dana ${CurrencyFormatter.format(purchase.grandTotal)} dari ${purchase.deviceTag ?? "HP"} sudah masuk ke ${purchase.paymentAccount ?? "rekening toko"}?',
      confirmText: 'Ya, Sudah Masuk',
      icon: Icons.account_balance_wallet_outlined,
    );
    if (confirmed == true && mounted) {
      final storeId = ref.read(authProvider).currentStore?.id;
      await ref.read(purchaseRepositoryProvider).markRefunded(purchase.id);
      if (!mounted) return;
      if (storeId != null) {
        await ref.read(paymentAccountListProvider.notifier).loadAccounts(storeId);
        if (!mounted) return;
        ref.read(reportControllerProvider.notifier).loadReport(storeId);
      }
      AppToast.showSuccess(context, 'Dana ditarik & saldo rekening bertambah');
      _loadRefunds();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final totalPending = _pendingRefunds.fold<double>(0.0, (acc, p) => acc + p.grandTotal);
    final totalCompleted = _completedRefunds.fold<double>(0.0, (acc, p) => acc + p.grandTotal);

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: AppColors.error.withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(11)),
                  child: const Icon(Icons.assignment_return_outlined, color: AppColors.error, size: 19),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Dana Tertahan', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Text('Monitor pengembalian dana belanja', style: TextStyle(fontSize: 11, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
                IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close_rounded, size: 20, color: context.textSub)),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(3.5),
              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(13), border: Border.all(color: border, width: 0.8)),
              child: Row(
                children: [
                  Expanded(child: _tabBtn('Tertahan (${_pendingRefunds.length})', 0)),
                  const SizedBox(width: 4),
                  Expanded(child: _tabBtn('Selesai (${_completedRefunds.length})', 1)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            RefundSummaryBanner(
              title: _selectedTab == 0 ? 'Total Dana Tertahan:' : 'Total Dana Masuk:',
              amount: _selectedTab == 0 ? totalPending : totalCompleted,
              countLabel: _selectedTab == 0 ? '${_pendingRefunds.length} Pesanan' : '${_completedRefunds.length} Diterima',
              isError: _selectedTab == 0,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : _selectedTab == 0
                      ? _buildList(_pendingRefunds, completed: false)
                      : _buildList(_completedRefunds, completed: true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tabBtn(String label, int index) {
    final isSelected = _selectedTab == index;
    return InkWell(
      onTap: () => setState(() => _selectedTab = index),
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? context.surfaceColor : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: isSelected ? [BoxShadow(color: Colors.black.withValues(alpha: context.isDark ? 0.24 : 0.05), blurRadius: 4, offset: const Offset(0, 1))] : null,
        ),
        child: Center(
          child: Text(label, style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600, color: isSelected ? context.textMain : context.textSub)),
        ),
      ),
    );
  }

  Widget _buildList(List<PurchaseModel> items, {required bool completed}) {
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(completed ? Icons.history_rounded : Icons.check_circle_outline_rounded, size: 42, color: completed ? context.textSub : (context.isDark ? const Color(0xFF4ADE80) : AppColors.success)),
            const SizedBox(height: 8),
            Text(completed ? 'Belum ada riwayat refund' : 'Tidak ada dana tertahan', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: context.textMain)),
            const SizedBox(height: 2),
            Text(completed ? 'Dana yang sudah masuk rekening tampil di sini' : 'Semua pengembalian dana sudah selesai', style: TextStyle(fontSize: 11, color: context.textSub), textAlign: TextAlign.center),
          ],
        ),
      );
    }
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 9),
      itemBuilder: (_, idx) => RefundItemCard(
        purchase: items[idx],
        isCompleted: completed,
        onConfirmRefund: completed ? null : () => _handleConfirmRefund(items[idx]),
      ),
    );
  }
}
