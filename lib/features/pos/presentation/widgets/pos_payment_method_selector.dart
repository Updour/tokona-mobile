import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/payment/domain/models/payment_account_model.dart';
import 'package:tokona/features/payment/presentation/controllers/payment_account_controller.dart';
import 'package:tokona/features/payment/presentation/widgets/add_payment_account_dialog.dart';

class PosPaymentMethodSelector extends ConsumerWidget {
  final List<PaymentAccountModel> accounts;
  final PaymentAccountModel? selectedAccount;
  final bool isKasbonSelected;
  final ValueChanged<PaymentAccountModel> onAccountSelected;
  final VoidCallback onKasbonSelected;

  const PosPaymentMethodSelector({
    super.key,
    required this.accounts,
    required this.selectedAccount,
    required this.isKasbonSelected,
    required this.onAccountSelected,
    required this.onKasbonSelected,
  });

  IconData _iconFor(String type) {
    switch (type) {
      case 'cash':
        return Icons.payments_rounded;
      case 'ewallet':
        return Icons.account_balance_wallet_rounded;
      case 'qris':
        return Icons.qr_code_2_rounded;
      default:
        return Icons.account_balance_rounded;
    }
  }

  String _subtitleFor(String type) {
    switch (type) {
      case 'cash':
        return 'Tunai';
      case 'ewallet':
        return 'E-Wallet';
      case 'qris':
        return 'QRIS';
      default:
        return 'Transfer';
    }
  }

  Future<void> _addAccount(BuildContext context, WidgetRef ref) async {
    HapticFeedback.lightImpact();
    final added = await AddPaymentAccountDialog.show(context);
    if (added == null) return;
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId != null) {
      await ref.read(paymentAccountListProvider.notifier).loadAccounts(storeId);
    }
    onAccountSelected(added);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = context.isDark;
    final unselectedBg = context.surfaceColor;
    final unselectedBorder = isDark ? const Color(0xFF334155) : AppColors.border;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Metode Pembayaran',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: context.textMain,
              ),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _addAccount(context, ref),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded, size: 14, color: AppColors.primary),
                      SizedBox(width: 3),
                      Text(
                        'Tambah Bank',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 58,
          child: ListView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            children: [
              ...accounts.map((acc) {
                final isSelected = !isKasbonSelected && selectedAccount?.id == acc.id;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _MethodTileCard(
                    title: acc.name,
                    subtitle: _subtitleFor(acc.type),
                    icon: _iconFor(acc.type),
                    accent: AppColors.primary,
                    isSelected: isSelected,
                    unselectedBg: unselectedBg,
                    unselectedBorder: unselectedBorder,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onAccountSelected(acc);
                    },
                  ),
                );
              }),
              _MethodTileCard(
                title: 'Kasbon',
                subtitle: 'Tempo',
                icon: Icons.handshake_rounded,
                accent: const Color(0xFFD97706),
                isSelected: isKasbonSelected,
                unselectedBg: unselectedBg,
                unselectedBorder: unselectedBorder,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onKasbonSelected();
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MethodTileCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final bool isSelected;
  final Color unselectedBg;
  final Color unselectedBorder;
  final VoidCallback onTap;

  const _MethodTileCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.isSelected,
    required this.unselectedBg,
    required this.unselectedBorder,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minWidth: 112, maxWidth: 170),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? accent.withValues(alpha: isDark ? 0.22 : 0.1)
                : unselectedBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? accent : unselectedBorder,
              width: isSelected ? 1.6 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: isSelected
                      ? accent
                      : accent.withValues(alpha: isDark ? 0.18 : 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  icon,
                  size: 16,
                  color: isSelected ? Colors.white : accent,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? accent : context.textMain,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: context.textSub,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
