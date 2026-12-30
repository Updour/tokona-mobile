import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/customer/domain/models/customer_model.dart';
import 'package:tokona/features/customer/presentation/widgets/ai_kasbon_wa_draft_sheet.dart';
import 'package:tokona/features/customer/presentation/widgets/customer_receivable_ledger_sheet.dart';
import 'package:tokona/features/customer/presentation/widgets/pay_kasbon_bottom_sheet.dart';
import 'package:tokona/features/settings/presentation/controllers/ai_assistant_settings_controller.dart';

class CustomerCard extends ConsumerWidget {
  final CustomerModel customer;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onTap;

  const CustomerCard({super.key, required this.customer, this.onEdit, this.onDelete, this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final aiCfg = ref.watch(aiAssistantSettingsProvider);
    final showWaDraft = customer.hasReceivable && aiCfg.masterEnabled && aiCfg.kasbonScore;
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accentBase = customer.isMember
        ? const Color(0xFF6366F1)
        : (customer.isGrosir ? const Color(0xFFD97706) : AppColors.primary);
    final accentFg = isDark ? Color.lerp(accentBase, Colors.white, 0.24)! : accentBase;
    final initial = customer.name.trim().isNotEmpty ? customer.name.trim().substring(0, 1).toUpperCase() : 'C';

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 0.9),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap ?? () => CustomerReceivableLedgerSheet.show(context, customer: customer),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: accentBase.withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(12)),
                  child: Center(child: Text(initial, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: accentFg))),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(customer.name, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6.5, vertical: 2),
                            decoration: BoxDecoration(color: accentBase.withValues(alpha: isDark ? 0.20 : 0.11), borderRadius: BorderRadius.circular(6)),
                            child: Text(customer.typeLabel, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: accentFg)),
                          ),
                        ],
                      ),
                      if (customer.phone?.isNotEmpty == true) ...[
                        const SizedBox(height: 3),
                        Row(children: [
                          Icon(Icons.phone_outlined, size: 12, color: context.textSub),
                          const SizedBox(width: 4),
                          Expanded(child: Text(customer.phone!, style: TextStyle(fontSize: 11, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis)),
                        ]),
                      ],
                      if (customer.address?.isNotEmpty == true) ...[
                        const SizedBox(height: 2),
                        Row(children: [
                          Icon(Icons.location_on_outlined, size: 12, color: context.textSub),
                          const SizedBox(width: 4),
                          Expanded(child: Text(customer.address!, style: TextStyle(fontSize: 11, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis)),
                        ]),
                      ],
                      if (customer.hasReceivable) ...[
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: () => PayKasbonBottomSheet.show(context, customer: customer),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: AppColors.error.withValues(alpha: isDark ? 0.20 : 0.09),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppColors.error.withValues(alpha: 0.35), width: 0.8),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.payments_outlined, size: 12, color: AppColors.error),
                              const SizedBox(width: 4),
                              Flexible(child: Text('Kasbon ${CurrencyFormatter.format(customer.receivableBalance)} • Bayar', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.error), maxLines: 1, overflow: TextOverflow.ellipsis)),
                            ]),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  icon: Icon(Icons.more_vert_rounded, size: 19, color: context.textSub),
                  padding: EdgeInsets.zero,
                  color: context.surfaceColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onSelected: (val) {
                    if (val == 'ledger') CustomerReceivableLedgerSheet.show(context, customer: customer);
                    if (val == 'pay') PayKasbonBottomSheet.show(context, customer: customer);
                    if (val == 'wa') AiKasbonWaDraftSheet.show(context, customerName: customer.name, customerPhone: customer.phone, unpaidAmount: customer.receivableBalance);
                    if (val == 'edit') onEdit?.call();
                    if (val == 'delete') onDelete?.call();
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'ledger', child: Row(children: [Icon(Icons.menu_book_rounded, size: 16, color: isDark ? const Color(0xFF2DD4BF) : AppColors.primary), const SizedBox(width: 8), Text('Buku Kasbon', style: TextStyle(fontSize: 12.5, color: context.textMain))])),
                    if (customer.hasReceivable)
                      const PopupMenuItem(value: 'pay', child: Row(children: [Icon(Icons.payments_outlined, size: 16, color: AppColors.error), SizedBox(width: 8), Text('Bayar Kasbon', style: TextStyle(fontSize: 12.5, color: AppColors.error))])),
                    if (showWaDraft)
                      const PopupMenuItem(value: 'wa', child: Row(children: [Icon(Icons.auto_awesome_rounded, size: 16, color: Color(0xFF059669)), SizedBox(width: 8), Text('Draft Tagih WA', style: TextStyle(fontSize: 12.5, color: Color(0xFF059669)))])),
                    if (onEdit != null)
                      PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_outlined, size: 16, color: context.textMain), const SizedBox(width: 8), Text('Ubah Data', style: TextStyle(fontSize: 12.5, color: context.textMain))])),
                    if (onDelete != null)
                      const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_outline_rounded, size: 16, color: AppColors.error), SizedBox(width: 8), Text('Hapus', style: TextStyle(fontSize: 12.5, color: AppColors.error))])),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
