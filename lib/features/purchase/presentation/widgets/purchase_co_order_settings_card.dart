import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';

class PurchaseCoOrderSettingsCard extends StatelessWidget {
  final bool addToStock;
  final ValueChanged<bool> onAddToStockChanged;
  final bool isFundedByPartner;
  final ValueChanged<bool> onFundedChanged;

  const PurchaseCoOrderSettingsCard({
    super.key,
    required this.addToStock,
    required this.onAddToStockChanged,
    required this.isFundedByPartner,
    required this.onFundedChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
        boxShadow: isDark ? null : [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 10, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.inventory_2_outlined, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Kirim langsung ke pemesan', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    Text('Stok etalase toko tidak berubah', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                  ],
                ),
              ),
              Transform.scale(
                scale: 0.82,
                child: Switch.adaptive(
                  value: !addToStock,
                  activeThumbColor: Colors.white,
                  activeTrackColor: const Color(0xFF16A34A),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onChanged: (val) => onAddToStockChanged(!val),
                ),
              ),
            ],
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          Row(
            children: [
              const Icon(Icons.account_balance_wallet_outlined, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Dibayar / ditalangi pemesan', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                    Text('Saldo kas toko tidak terpotong', style: TextStyle(fontSize: 10, color: AppColors.textMuted)),
                  ],
                ),
              ),
              Transform.scale(
                scale: 0.82,
                child: Switch.adaptive(
                  value: isFundedByPartner,
                  activeThumbColor: Colors.white,
                  activeTrackColor: const Color(0xFF16A34A),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onChanged: onFundedChanged,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
