import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/pos/presentation/controllers/cart_controller.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/settings/data/daos/tokona_ai_dao.dart';
import 'package:tokona/features/settings/presentation/controllers/ai_assistant_settings_controller.dart';

class PosUpsellBar extends ConsumerStatefulWidget {
  const PosUpsellBar({super.key});

  @override
  ConsumerState<PosUpsellBar> createState() => _PosUpsellBarState();
}

class _PosUpsellBarState extends ConsumerState<PosUpsellBar> {
  List<UpsellProductHint> _hints = [];
  String _lastKey = '';

  Future<void> _loadHints(List<String> ids) async {
    final key = ids.join(',');
    if (key == _lastKey) return;
    _lastKey = key;
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null || ids.isEmpty) {
      if (mounted) setState(() => _hints = []);
      return;
    }
    final db = await AppDatabase.instance.database;
    final res = await const TokonaAiDao().getFrequentlyBoughtTogether(db, storeId: storeId, cartProductIds: ids);
    if (mounted) setState(() => _hints = res);
  }

  @override
  Widget build(BuildContext context) {
    final cfg = ref.watch(aiAssistantSettingsProvider);
    if (!cfg.masterEnabled || !cfg.posUpsell) return const SizedBox.shrink();

    final cartIds = ref.watch(cartProvider.select((c) => c.items.map((e) => e.product.id).toList()));
    if (cartIds.isEmpty) return const SizedBox.shrink();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadHints(cartIds));

    if (_hints.isEmpty) return const SizedBox.shrink();
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sering dibeli bareng:', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: context.textSub)),
          const SizedBox(height: 5),
          SizedBox(
            height: 30,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _hints.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, i) {
                final h = _hints[i];
                return InkWell(
                  onTap: () {
                    final products = ref.read(productListProvider).products;
                    final found = products.where((p) => p.id == h.productId);
                    if (found.isNotEmpty) {
                      ref.read(cartProvider.notifier).addToCart(found.first);
                    }
                  },
                  borderRadius: BorderRadius.circular(99),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.16 : 0.09),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: border),
                    ),
                    child: Text('+ ${h.productName}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent)),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
