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
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => ReportMetricTooltip(item: item),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final borderColor = isDark ? Colors.white.withValues(alpha: 0.10) : const Color(0xFFE2E8F0);

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 26, vertical: 20),
      elevation: 0,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 330),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF131C2E) : context.surfaceColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: 1.0),
            boxShadow: [
              BoxShadow(color: accent.withValues(alpha: isDark ? 0.14 : 0.10), blurRadius: 24, offset: const Offset(0, 8)),
              BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.14), blurRadius: 18, offset: const Offset(0, 6)),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                final nav = Navigator.of(context);
                nav.pop();
                ReportMetricGuideSheet.show(nav.context, highlightKey: item.key);
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: isDark ? 0.18 : 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.insights_rounded, size: 17, color: accent),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.title,
                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: context.textMain, letterSpacing: -0.2),
                          ),
                        ),
                        InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          borderRadius: BorderRadius.circular(99),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(Icons.close_rounded, size: 17, color: context.textSub),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item.meaning,
                      style: TextStyle(fontSize: 12.5, color: context.textSub, height: 1.45),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.12 : 0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: accent.withValues(alpha: 0.22), width: 0.7),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.auto_awesome_outlined, size: 13.5, color: accent),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              item.source,
                              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: accent),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(Icons.chevron_right_rounded, size: 15, color: accent),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
