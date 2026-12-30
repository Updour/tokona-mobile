import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/report/presentation/widgets/report_metric_guide_sheet.dart';

class ReportMetricTooltip extends StatelessWidget {
  final MetricGuideItem item;

  const ReportMetricTooltip({super.key, required this.item});

  static Future<void> show(BuildContext context, {required String guideKey}) {
    final item = ReportMetricGuideSheet.findByKey(guideKey);
    if (item == null) {
      return ReportMetricGuideSheet.show(context, highlightKey: guideKey);
    }
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (_) => ReportMetricTooltip(item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
      elevation: 0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Material(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(14),
          elevation: 8,
          shadowColor: Colors.black.withValues(alpha: isDark ? 0.5 : 0.18),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              final nav = Navigator.of(context);
              nav.pop();
              ReportMetricGuideSheet.show(nav.context, highlightKey: item.key);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: context.textMain),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.meaning,
                    style: TextStyle(fontSize: 11.5, color: context.textSub, height: 1.38),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${item.source}',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: accent),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),  
    );
  }
}
