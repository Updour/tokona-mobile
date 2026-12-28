import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/purchase/data/services/shipment_city_geocoder.dart';
import 'package:tokona/features/purchase/domain/models/shipment_tracking_result.dart';

class ShipmentTimelineTile extends StatefulWidget {
  final TrackingTimelinePoint point;
  final bool isFirst;
  final bool isLast;
  final int index;
  final ValueChanged<String>? onCall;

  const ShipmentTimelineTile({
    super.key,
    required this.point,
    required this.isFirst,
    required this.isLast,
    this.index = 0,
    this.onCall,
  });

  @override
  State<ShipmentTimelineTile> createState() => _ShipmentTimelineTileState();
}

class _ShipmentTimelineTileState extends State<ShipmentTimelineTile> with SingleTickerProviderStateMixin {
  AnimationController? _radarCtrl;

  @override
  void initState() {
    super.initState();
    if (widget.isFirst) {
      _radarCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1600),
      )..repeat();
    }
  }

  @override
  void dispose() {
    _radarCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final point = widget.point;
    final isFirst = widget.isFirst;
    final isLast = widget.isLast;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textMain = isDark ? Colors.white : AppColors.textPrimary;
    final textSub = isDark ? const Color(0xFFCBD5E1) : AppColors.textSecondary;
    final textMuted = isDark ? const Color(0xFF94A3B8) : AppColors.textMuted;
    final activeColor = isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0F766E);
    final activeDotColor = isDark ? const Color(0xFF22C55E) : const Color(0xFF16A34A);
    final inactiveDotColor = isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1);
    final lineColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final activeCardBg = isDark ? const Color(0xFF0F2A22) : const Color(0xFFF0FDF4);
    final activeBorder = isDark ? const Color(0xFF1E5A46) : const Color(0xFFBBF7D0);
    final phoneColor = isDark ? const Color(0xFF4ADE80) : const Color(0xFF16A34A);

    final delayMs = (widget.index * 45).clamp(0, 320);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 280 + delayMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(offset: Offset(0, (1 - value) * 10), child: child),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 26,
              child: Column(
                children: [
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (isFirst && _radarCtrl != null)
                          AnimatedBuilder(
                            animation: _radarCtrl!,
                            builder: (_, _) {
                              final t = _radarCtrl!.value;
                              return Container(
                                width: 10 + (t * 12),
                                height: 10 + (t * 12),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: activeDotColor.withValues(alpha: (1 - t) * 0.45),
                                ),
                              );
                            },
                          ),
                        Container(
                          width: isFirst ? 11 : 8,
                          height: isFirst ? 11 : 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isFirst ? activeDotColor : inactiveDotColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isLast) Expanded(child: Container(width: 2, color: lineColor)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: isFirst ? const EdgeInsets.all(11) : const EdgeInsets.fromLTRB(4, 1, 4, 4),
                decoration: isFirst
                    ? BoxDecoration(
                        color: activeCardBg,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: activeBorder),
                      )
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            point.statusName,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isFirst ? FontWeight.w800 : FontWeight.w600,
                              color: isFirst ? activeColor : textMain,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          point.scanTime,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: isFirst ? FontWeight.w700 : FontWeight.w500,
                            color: isFirst ? activeColor : textMuted,
                          ),
                        ),
                      ],
                    ),
                    () {
                      final hub = (point.location != null && point.location!.trim().isNotEmpty)
                          ? point.location!.trim()
                          : ShipmentCityGeocoder.extractHubName(point.description, short: true);
                      if (hub == null || hub.isEmpty) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.location_on_rounded, size: 11.5, color: activeColor),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                hub,
                                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: activeColor),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      );
                    }(),
                    const SizedBox(height: 3),
                    Text(
                      point.description,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.38,
                        color: isFirst ? textMain : textSub,
                      ),
                    ),
                    if (point.officerName != null || (point.contactPhone != null && point.contactPhone!.trim().isNotEmpty)) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (point.officerName != null)
                            Text('Petugas: ${point.officerName}', style: TextStyle(fontSize: 10.5, color: textMuted)),
                          if (point.contactPhone != null && point.contactPhone!.trim().isNotEmpty)
                            InkWell(
                              onTap: () => widget.onCall?.call(point.contactPhone!),
                              borderRadius: BorderRadius.circular(6),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.phone_in_talk_rounded, size: 12, color: phoneColor),
                                    const SizedBox(width: 3),
                                    Text(point.contactPhone!, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: phoneColor)),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
