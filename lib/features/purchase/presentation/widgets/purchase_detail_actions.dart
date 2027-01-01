import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/purchase/data/daos/purchase_return_dao.dart';
import 'package:tokona/features/purchase/domain/models/purchase_model.dart';
import 'package:tokona/features/purchase/presentation/controllers/purchase_return_settings_controller.dart';

class PurchaseDetailReceivedActions extends ConsumerStatefulWidget {
  final PurchaseModel purchase;
  final VoidCallback onRevertToShipping;
  final VoidCallback onOpenReturn;

  const PurchaseDetailReceivedActions({
    super.key,
    required this.purchase,
    required this.onRevertToShipping,
    required this.onOpenReturn,
  });

  @override
  ConsumerState<PurchaseDetailReceivedActions> createState() =>
      _PurchaseDetailReceivedActionsState();
}

class _PurchaseDetailReceivedActionsState
    extends ConsumerState<PurchaseDetailReceivedActions> {
  bool _checking = true;
  bool _hasReturnableStock = true;

  @override
  void initState() {
    super.initState();
    _checkEligibility();
  }

  Future<void> _checkEligibility() async {
    final map = await const PurchaseReturnDao().getReturnableQtyMap(widget.purchase);
    final totalReturnable = map.values.fold<double>(0.0, (a, b) => a + b);
    if (!mounted) return;
    setState(() {
      _hasReturnableStock = totalReturnable > 0;
      _checking = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final settings = ref.watch(purchaseReturnSettingsProvider);
    final daysSince = DateTime.now().difference(widget.purchase.updatedAt).inDays;
    final isExpired = daysSince > settings.returnWindowDays;
    final canReturn = !_checking && !isExpired && _hasReturnableStock;

    String? blockedReason;
    if (!_checking) {
      if (isExpired) {
        blockedReason = 'Batas retur ${settings.returnWindowDays} hari telah berakhir ($daysSince hari sejak diterima).';
      } else if (!_hasReturnableStock) {
        blockedReason = 'Barang sudah terjual di kasir sehingga tidak dapat diretur.';
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (blockedReason != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
            ),
            child: Text(
              blockedReason,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.error),
              textAlign: TextAlign.center,
            ),
          ),
        ],
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: widget.onRevertToShipping,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: isDark ? const Color(0xFF78350F) : const Color(0xFFFDE68A)),
                  backgroundColor: isDark ? const Color(0xFF2B1F09) : const Color(0xFFFFFBEB),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  'Kembali ke OTW',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: canReturn ? widget.onOpenReturn : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                  disabledForegroundColor: isDark ? Colors.white38 : const Color(0xFF94A3B8),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  _checking
                      ? 'Cek Retur...'
                      : isExpired
                          ? 'Lewat ${settings.returnWindowDays} Hari'
                          : !_hasReturnableStock
                              ? 'Sudah Terjual'
                              : 'Ajukan Retur',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
