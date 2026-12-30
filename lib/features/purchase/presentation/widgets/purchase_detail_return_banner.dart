import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/purchase/data/daos/purchase_return_dao.dart';
import 'package:tokona/features/purchase/domain/models/purchase_return_model.dart';
import 'package:tokona/features/purchase/presentation/widgets/purchase_return_detail_sheet.dart';

class PurchaseDetailReturnBanner extends StatefulWidget {
  final String purchaseId;
  const PurchaseDetailReturnBanner({super.key, required this.purchaseId});

  @override
  State<PurchaseDetailReturnBanner> createState() => _PurchaseDetailReturnBannerState();
}

class _PurchaseDetailReturnBannerState extends State<PurchaseDetailReturnBanner> {
  List<PurchaseReturnModel> _returns = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await const PurchaseReturnDao().getByPurchaseId(widget.purchaseId);
    if (mounted) setState(() => _returns = list);
  }

  @override
  Widget build(BuildContext context) {
    if (_returns.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _returns.map((ret) {
        final color = ret.isCompleted
            ? AppColors.success
            : (ret.isRejected ? AppColors.error : AppColors.warning);
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: InkWell(
            onTap: () async {
              final changed = await PurchaseReturnDetailSheet.show(context, ret);
              if (changed == true) _load();
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${ret.returnType.label} • ${ret.status.label}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color)),
                      Text(
                        '${CurrencyFormatter.format(ret.refundAmount)}${ret.returnTrackingNumber != null ? " • Resi: ${ret.returnTrackingNumber}" : " • Ketuk untuk detail & stok"}',
                        style: TextStyle(fontSize: 11, color: context.textMain),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ]),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 18, color: color),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
