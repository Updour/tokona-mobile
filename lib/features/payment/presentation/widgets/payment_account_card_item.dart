import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/payment/domain/models/payment_account_model.dart';

class PaymentAccountCardItem extends StatelessWidget {
  final PaymentAccountModel account;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const PaymentAccountCardItem({
    super.key,
    required this.account,
    required this.onEdit,
    required this.onDelete,
  });

  ({IconData icon, Color color, String badge}) _resolveStyle(String name, String type) {
    final lower = name.toLowerCase();
    if (type == 'cash' || lower.contains('tunai') || lower.contains('laci')) {
      return (icon: Icons.payments_rounded, color: const Color(0xFF059669), badge: 'Kas Laci');
    }
    if (type == 'qris' || lower.contains('qris')) {
      return (icon: Icons.qr_code_2_rounded, color: const Color(0xFF7C3AED), badge: 'QRIS');
    }
    if (type == 'ewallet' || lower.contains('dana') || lower.contains('gopay') || lower.contains('ovo')) {
      return (icon: Icons.account_balance_wallet_rounded, color: const Color(0xFFD97706), badge: 'E-Wallet');
    }
    if (lower.contains('bca')) return (icon: Icons.account_balance_rounded, color: const Color(0xFF00569E), badge: 'Bank BCA');
    if (lower.contains('mandiri')) return (icon: Icons.account_balance_rounded, color: const Color(0xFF0284C7), badge: 'Mandiri');
    if (lower.contains('bri')) return (icon: Icons.account_balance_rounded, color: const Color(0xFF00529C), badge: 'Bank BRI');
    if (lower.contains('seabank')) return (icon: Icons.account_balance_rounded, color: const Color(0xFFEA580C), badge: 'SeaBank');
    return (icon: Icons.account_balance_rounded, color: const Color(0xFF2563EB), badge: 'Bank');
  }

  void _copyAccountNumber(BuildContext context) {
    if (account.accountNumber?.isNotEmpty != true) return;
    Clipboard.setData(ClipboardData(text: account.accountNumber!));
    HapticFeedback.lightImpact();
    AppToast.showSuccess(context, 'Nomor rekening disalin');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final style = _resolveStyle(account.name, account.type);
    final fg = isDark ? Color.lerp(style.color, Colors.white, 0.28)! : style.color;
    final balanceColor = account.currentBalance < 0
        ? AppColors.error
        : (isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E));

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 0.9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: style.color.withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(11)),
                child: Icon(style.icon, color: fg, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(account.name, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: style.color.withValues(alpha: isDark ? 0.20 : 0.10), borderRadius: BorderRadius.circular(6)),
                          child: Text(style.badge, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: fg)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    if (account.accountNumber?.isNotEmpty == true)
                      InkWell(
                        onTap: () => _copyAccountNumber(context),
                        borderRadius: BorderRadius.circular(4),
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                account.holderName?.trim().isNotEmpty == true
                                    ? '${account.accountNumber!} • ${account.holderName!.trim()}'
                                    : account.accountNumber!,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: context.textSub),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.copy_rounded, size: 11.5, color: context.textSub),
                          ],
                        ),
                      )
                    else
                      Text('Kas tunai operasional toko', style: TextStyle(fontSize: 11, color: context.textSub)),
                  ],
                ),
              ),
              IconButton(icon: Icon(Icons.edit_outlined, size: 18, color: context.textSub), visualDensity: VisualDensity.compact, onPressed: onEdit),
              IconButton(icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error), visualDensity: VisualDensity.compact, onPressed: onDelete),
            ],
          ),
          const SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(10), border: Border.all(color: border, width: 0.7)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Saldo Tersedia', style: TextStyle(fontSize: 11, color: context.textSub, fontWeight: FontWeight.w600)),
                Text(CurrencyFormatter.format(account.currentBalance), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: balanceColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
