import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/customer/presentation/widgets/customer_list_bottom_sheet.dart';
import 'package:tokona/features/pos/presentation/widgets/sales_history_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/ai_restock_draft_sheet.dart';
import 'package:tokona/features/settings/data/daos/tokona_ai_dao.dart';
import 'package:tokona/features/settings/presentation/controllers/ai_assistant_settings_controller.dart';

class BerandaAiBriefingCard extends ConsumerStatefulWidget {
  const BerandaAiBriefingCard({super.key});

  @override
  ConsumerState<BerandaAiBriefingCard> createState() => _BerandaAiBriefingCardState();
}

class _BerandaAiBriefingCardState extends ConsumerState<BerandaAiBriefingCard> {
  DailyBriefingData? _data;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    final horizon = ref.read(aiAssistantSettingsProvider).restockHorizonDays;
    final db = await AppDatabase.instance.database;
    final d = await const TokonaAiDao().getDailyBriefing(db, storeId: storeId, horizonDays: horizon);
    if (mounted) setState(() => _data = d);
  }

  @override
  Widget build(BuildContext context) {
    final cfg = ref.watch(aiAssistantSettingsProvider);
    if (!cfg.masterEnabled || !cfg.dailyBriefing) return const SizedBox.shrink();
    final d = _data;
    if (d == null) return const SizedBox.shrink();
    if (d.criticalRestockCount == 0 && d.overdueKasbonCount == 0 && d.pendingTransferCount == 0 && d.deltaPct == null) {
      return const SizedBox.shrink();
    }

    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final amber = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    final red = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: isDark ? 0.25 : 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.auto_awesome_rounded, size: 13.5, color: accent),
              const SizedBox(width: 5),
              Text('BRIEFING HARI INI', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: accent, letterSpacing: 0.5)),
              const Spacer(),
              if (d.deltaPct != null)
                Text(
                  'Omset ${d.deltaPct! >= 0 ? '+' : ''}${d.deltaPct!.toStringAsFixed(0)}% vs kmrn',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: d.deltaPct! >= 0 ? green : red),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (d.criticalRestockCount > 0 && cfg.autoRestockDraft)
                _actionChip('${d.criticalRestockCount} Restok Kritis', red, () => AiRestockDraftSheet.show(context)),
              if (d.overdueKasbonCount > 0)
                _actionChip('${d.overdueKasbonCount} Kasbon Telat', amber, () => CustomerListBottomSheet.show(context)),
              if (d.pendingTransferCount > 0)
                _actionChip('${d.pendingTransferCount} Transfer Pending', accent, () => SalesHistorySheet.show(context)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionChip(String label, Color color, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: context.isDark ? 0.18 : 0.10),
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color)),
        ),
      );
}
