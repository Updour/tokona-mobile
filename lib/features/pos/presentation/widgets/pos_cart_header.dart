import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/widgets/app_dialog.dart';
import 'package:tokona/features/pos/presentation/controllers/cart_controller.dart';
import 'package:tokona/features/pos/presentation/widgets/hold_cart_dialog.dart';
import 'package:tokona/features/settings/presentation/controllers/app_appearance_controller.dart';

class PosCartHeader extends ConsumerWidget {
  final int totalItemCount;
  final bool isNotEmpty;
  final AppColorPreset preset;
  final TextEditingController customerController;

  const PosCartHeader({
    super.key,
    required this.totalItemCount,
    required this.isNotEmpty,
    required this.preset,
    required this.customerController,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(children: [
      Container(width: 40, height: 40, decoration: BoxDecoration(gradient: preset.gradient, borderRadius: BorderRadius.circular(13)), child: const Icon(Icons.shopping_bag_rounded, color: Colors.white, size: 20)),
      const SizedBox(width: 11),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Pembayaran', style: AppTypography.headingSmall.copyWith(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
        Text('$totalItemCount item di keranjang', style: AppTypography.bodySmall.copyWith(fontSize: 11.5, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
      ])),
      const SizedBox(width: 8),
      if (isNotEmpty) _actionBtn(context, Icons.pause_circle_outline_rounded, 'Simpan Pesanan', const Color(0xFFD97706), () async {
        HapticFeedback.lightImpact();
        final held = await HoldCartDialog.show(context, initialCustomerName: customerController.text.trim());
        if (held == true && context.mounted) Navigator.of(context).pop();
      }),
      const SizedBox(width: 6),
      _actionBtn(context, Icons.delete_outline_rounded, 'Kosongkan Keranjang', const Color(0xFFEF4444), () async {
        HapticFeedback.mediumImpact();
        final ok = await AppDialog.showConfirmation(context, title: 'Kosongkan Keranjang?', message: 'Semua item yang sudah dipilih akan dihapus.', confirmText: 'Kosongkan', isDestructive: true, icon: Icons.delete_outline_rounded);
        if (ok == true && context.mounted) { ref.read(cartProvider.notifier).clearCart(); Navigator.of(context).pop(); }
      }),
      const SizedBox(width: 4),
      IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close_rounded, size: 20, color: context.textSub), padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32, minHeight: 32)),
    ]);
  }

  Widget _actionBtn(BuildContext context, IconData icon, String tooltip, Color color, VoidCallback onTap) => Tooltip(
        message: tooltip,
        child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(10), child: Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(color: color.withValues(alpha: context.isDark ? 0.20 : 0.10), borderRadius: BorderRadius.circular(10)), child: Icon(icon, size: 17, color: color))),
      );
}
