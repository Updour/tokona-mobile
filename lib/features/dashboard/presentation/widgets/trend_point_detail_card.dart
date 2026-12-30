import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';

typedef TrendDetailItem = ({String name, double qty, double total});

class TrendPointDetailCard extends StatelessWidget {
  final String dateString;
  final double totalAmount;
  final double? profitAmount;
  final Color accentColor;
  final List<TrendDetailItem> items;

  const TrendPointDetailCard({
    super.key,
    required this.dateString,
    required this.totalAmount,
    this.profitAmount,
    required this.accentColor,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final preview = items.take(4).toList();
    final extra = items.length - preview.length;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(anim),
          child: child,
        ),
      ),
      child: Container(
        key: ValueKey('$dateString-$totalAmount-${items.length}'),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: context.subtleBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: accentColor.withValues(alpha: 0.35), width: 0.9),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 6, height: 6, decoration: BoxDecoration(color: accentColor, shape: BoxShape.circle)),
                  const SizedBox(width: 5),
                  Text(dateString, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: context.textSub)),
                ]),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(CurrencyFormatter.format(totalAmount), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: accentColor)),
                    if (profitAmount != null) ...[
                      const SizedBox(width: 8),
                      Text('Laba ${CurrencyFormatter.format(profitAmount!)}', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: isDark ? const Color(0xFF34D399) : const Color(0xFF059669))),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 5),
            Divider(height: 1, color: border),
            const SizedBox(height: 5),
            if (preview.isEmpty)
              Text('Ketuk titik/batang tanggal untuk melihat rincian barang', style: TextStyle(fontSize: 10.5, color: context.textSub))
            else ...[
              ...preview.map((it) => Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '• ${it.name} (${it.qty.toStringAsFixed(0)}x)',
                            style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: context.textMain),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(CurrencyFormatter.format(it.total), style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: context.textSub)),
                      ],
                    ),
                  )),
              if (extra > 0) Text('+$extra barang lainnya', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: accentColor)),
            ],
          ],
        ),
      ),
    );
  }
}
