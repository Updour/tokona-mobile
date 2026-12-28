import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/purchase/data/services/shipment_city_geocoder.dart';
import 'package:tokona/features/purchase/domain/models/shipment_tracking_result.dart';
import 'package:tokona/features/purchase/presentation/utils/route_map_helper.dart';
import 'package:tokona/features/purchase/presentation/widgets/shipment_full_route_map_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/shipment_route_map_painter.dart';

class ShipmentRouteMapCard extends StatefulWidget {
  final ShipmentTrackingResult result;

  const ShipmentRouteMapCard({super.key, required this.result});

  @override
  State<ShipmentRouteMapCard> createState() => _ShipmentRouteMapCardState();
}

class _ShipmentRouteMapCardState extends State<ShipmentRouteMapCard> with TickerProviderStateMixin {
  late final AnimationController _moveCtrl;
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _moveCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 3000))..forward();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1700))..repeat();
  }

  @override
  void didUpdateWidget(covariant ShipmentRouteMapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.result.waybillNo != widget.result.waybillNo ||
        oldWidget.result.latestStatus != widget.result.latestStatus) {
      _moveCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _moveCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  bool get _isCargo {
    final c = widget.result.courierName.toLowerCase();
    return c.contains('cargo') || c.contains('kargo') || c.contains('indah') || c.contains('dakota') || c.contains('jtr') || c.contains('sentral');
  }

  double get _targetProgress {
    final res = widget.result;
    if (res.isDelivered) return 1.0;
    final status = res.latestStatus.toLowerCase();
    if (status.contains('antar') || status.contains('kurir') || status.contains('delivery')) return 0.84;
    if (status.contains('transit') || status.contains('hub') || status.contains('sortir') || status.contains('menuju')) {
      return (0.45 + (res.timeline.length * 0.06)).clamp(0.48, 0.76);
    }
    if (status.contains('pick') || status.contains('jemput') || status.contains('terima di')) return 0.25;
    return (0.18 + (res.timeline.length * 0.08)).clamp(0.18, 0.82);
  }

  List<RouteWaypoint> _buildWaypoints() {
    final res = widget.result;
    final originLabel = res.originCity ?? 'Asal';
    final destLabel = res.destinationCity ?? 'Tujuan';
    final middle = <RouteWaypoint>[];
    final chronological = res.timeline.reversed.toList();
    for (int i = 0; i < chronological.length; i++) {
      final p = chronological[i];
      String label;
      if (p.location != null && p.location!.trim().isNotEmpty) {
        label = p.location!.trim();
      } else {
        label = ShipmentCityGeocoder.extractHubName(p.description, short: true) ?? p.statusName;
      }
      final lower = label.toLowerCase();
      if (lower == 'in transit' || lower == 'update pengiriman' || lower == 'preparing to ship') {
        final fallbackHub = ShipmentCityGeocoder.extractHubName(p.description, short: true);
        if (fallbackHub != null) label = fallbackHub;
      }
      if (middle.length < 4 && (middle.isEmpty || middle.last.label != label)) {
        middle.add(RouteWaypoint(label: label, time: p.scanTime, reached: true, isCurrent: i == chronological.length - 1));
      }
    }
    return [
      RouteWaypoint(label: originLabel, reached: true),
      ...middle,
      RouteWaypoint(label: destLabel, reached: res.isDelivered, isCurrent: res.isDelivered),
    ];
  }

  void _openFullMap(List<RouteWaypoint> waypoints, double targetProgress) {
    ShipmentFullRouteMapSheet.show(
      context,
      result: widget.result,
      waypoints: waypoints,
      progress: targetProgress,
      isCargo: _isCargo,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final waypoints = _buildWaypoints();
    final target = _targetProgress;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            onTap: () => _openFullMap(waypoints, target),
            child: SizedBox(
              height: 152,
              child: AnimatedBuilder(
                animation: Listenable.merge([_moveCtrl, _pulseCtrl]),
                builder: (_, _) {
                  final p = RouteMapHelper.stopAndGoProgress(_moveCtrl.value, waypoints.length, target);
                  return LayoutBuilder(
                    builder: (_, box) {
                      final size = Size(box.maxWidth, box.maxHeight);
                      final pos = ShipmentRouteMapPainter.pointAt(size, p);
                      final angle = ShipmentRouteMapPainter.angleAt(size, p);
                      final pulse = _pulseCtrl.value;
                      final activeIdx = waypoints.length > 1
                          ? (p * (waypoints.length - 1)).round().clamp(0, waypoints.length - 1)
                          : 0;
                      final activeLabel = waypoints.isNotEmpty ? waypoints[activeIdx].label : widget.result.courierName;
                      final shortLabel = activeLabel.length > 18 ? '${activeLabel.substring(0, 17)}…' : activeLabel;
                      return Stack(
                        children: [
                          CustomPaint(
                            size: size,
                            painter: ShipmentRouteMapPainter(
                              isDark: isDark,
                              isDelivered: widget.result.isDelivered,
                              progress: p,
                              waypoints: waypoints,
                            ),
                          ),
                          Positioned(
                            left: (pos.dx - 56).clamp(6.0, size.width - 118),
                            top: (pos.dy - 44).clamp(4.0, size.height - 58),
                            child: Container(
                              constraints: const BoxConstraints(maxWidth: 112),
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: (widget.result.isDelivered ? const Color(0xFF10B981) : const Color(0xFF0284C7)),
                                borderRadius: BorderRadius.circular(6),
                                boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 1))],
                              ),
                              child: Text(
                                shortLabel,
                                style: const TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800, color: Colors.white),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ),
                          Positioned(
                            left: pos.dx - 20,
                            top: pos.dy - 20,
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 18 + (pulse * 18),
                                    height: 18 + (pulse * 18),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: (widget.result.isDelivered ? const Color(0xFF10B981) : const Color(0xFF0EA5E9))
                                          .withValues(alpha: (1 - pulse) * 0.42),
                                    ),
                                  ),
                                  Transform.rotate(
                                    angle: widget.result.isDelivered ? 0 : angle * 0.35,
                                    child: Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: widget.result.isDelivered ? const Color(0xFF10B981) : const Color(0xFF0284C7),
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white, width: 2),
                                        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2))],
                                      ),
                                      child: Icon(
                                        widget.result.isDelivered
                                            ? Icons.check_rounded
                                            : (_isCargo ? Icons.local_shipping_rounded : Icons.two_wheeler_rounded),
                                        color: Colors.white,
                                        size: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            top: 8,
                            left: 10,
                            child: _mapPill(
                              isDark: isDark,
                              icon: _isCargo ? Icons.local_shipping_outlined : Icons.two_wheeler_outlined,
                              label: widget.result.isDelivered ? 'Paket Tiba' : 'Posisi • ${(target * 100).round()}%',
                            ),
                          ),
                          Positioned(
                            top: 8,
                            right: 10,
                            child: _mapPill(
                              isDark: isDark,
                              icon: Icons.open_in_full_rounded,
                              label: 'Perbesar',
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            child: Row(
              children: [
                Icon(Icons.route_rounded, size: 14, color: isDark ? const Color(0xFF2DD4BF) : AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${waypoints.length} titik rute • Ketuk peta untuk zoom',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _moveCtrl.forward(from: 0),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.replay_rounded, size: 13, color: isDark ? const Color(0xFF2DD4BF) : AppColors.primary),
                      const SizedBox(width: 3),
                      Text('Ulangi', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isDark ? const Color(0xFF2DD4BF) : AppColors.primary)),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _mapPill({required bool isDark, required IconData icon, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: (isDark ? const Color(0xFF0F172A) : Colors.white).withValues(alpha: 0.90),
        borderRadius: BorderRadius.circular(10),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: isDark ? const Color(0xFF38BDF8) : AppColors.primary),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isDark ? Colors.white : AppColors.textPrimary)),
        ],
      ),
    );
  }
}
