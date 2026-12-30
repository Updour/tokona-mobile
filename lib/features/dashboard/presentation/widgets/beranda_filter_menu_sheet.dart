import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/report/domain/models/report_filter_type.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';

class BerandaFilterMenuSheet {
  static void show(BuildContext context, WidgetRef ref, ReportFilterType currentFilter) {
    HapticFeedback.lightImpact();
    final store = ref.read(authProvider).currentStore;
    if (store == null) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.4),
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
        const filters = [
          ReportFilterType.today,
          ReportFilterType.yesterday,
          ReportFilterType.last7Days,
          ReportFilterType.thisMonth,
          ReportFilterType.thisYear,
        ];
        return SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(
              color: ctx.surfaceColor,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.08),
                  blurRadius: 20,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Rentang Waktu Omzet', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ctx.textMain)),
                    IconButton(
                      icon: Icon(Icons.close_rounded, size: 19, color: ctx.textSub),
                      onPressed: () => Navigator.pop(ctx),
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...filters.map((filter) {
                  final isSelected = filter == currentFilter;
                  final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 7),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.09) : ctx.subtleBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? accent.withValues(alpha: 0.45) : border,
                        width: 0.9,
                      ),
                    ),
                    child: ListTile(
                      dense: true,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 1),
                      title: Text(
                        filter.label,
                        style: TextStyle(
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                          fontSize: 13,
                          color: isSelected ? accent : ctx.textMain,
                        ),
                      ),
                      trailing: isSelected
                          ? Icon(Icons.check_circle_rounded, color: accent, size: 18)
                          : null,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        ref.read(reportControllerProvider.notifier).changeFilter(store.id, filter);
                        Navigator.pop(ctx);
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}
