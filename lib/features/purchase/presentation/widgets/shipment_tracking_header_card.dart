import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/purchase/data/services/shipment_city_geocoder.dart';
import 'package:tokona/features/purchase/domain/models/shipment_tracking_result.dart';

class ShipmentTrackingHeaderCard extends StatefulWidget {
  final ShipmentTrackingResult result;
  final String? supplierName;
  final String? storeName;

  const ShipmentTrackingHeaderCard({super.key, required this.result, this.supplierName, this.storeName});

  @override
  State<ShipmentTrackingHeaderCard> createState() => _ShipmentTrackingHeaderCardState();
}

class _ShipmentTrackingHeaderCardState extends State<ShipmentTrackingHeaderCard> with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  String _formatUpdatedAt(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]}, $hh:$mm';
  }

  String? _cleanCity(String? raw) {
    final s = raw?.trim() ?? '';
    return (s.isEmpty || s.contains('***')) ? null : s;
  }

  String? _hubFromTimeline(Iterable<TrackingTimelinePoint> pts) {
    for (final p in pts) {
      final loc = p.location?.trim();
      if (loc != null && loc.isNotEmpty) return loc;
      final hub = ShipmentCityGeocoder.extractHubName(p.description, short: true);
      if (hub != null && hub.trim().isNotEmpty) return hub.trim();
    }
    return null;
  }

  String? _extractRecipientName(List<TrackingTimelinePoint> timeline) {
    for (final p in timeline) {
      final m = RegExp(r'(?:diterima oleh|received by|penerima)\s*[:\-]?\s*([A-Za-z][A-Za-z\s\.]{1,28})', caseSensitive: false).firstMatch('${p.statusName} ${p.description}');
      if (m != null) return m.group(1)?.trim();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final res = widget.result;
    final isDelivered = res.isDelivered;
    final originLabel = _cleanCity(res.originCity) ?? _hubFromTimeline(res.timeline.reversed) ?? 'Asal Paket';
    final destCity = _cleanCity(res.destinationCity);
    final destLabel = destCity ?? _hubFromTimeline(res.timeline) ?? 'Tujuan';
    final destCaption = (destCity != null || isDelivered) ? 'Kota Tujuan' : 'Posisi Terakhir';
    final senderSub = (widget.supplierName?.trim().isNotEmpty == true) ? widget.supplierName!.trim() : null;
    final receiverName = isDelivered ? _extractRecipientName(res.timeline) : null;
    final destSub = receiverName != null ? 'Diterima: $receiverName' : ((widget.storeName?.trim().isNotEmpty == true) ? widget.storeName!.trim() : null);
    final gradient = isDelivered
        ? const [Color(0xFF059669), Color(0xFF047857)]
        : const [Color(0xFF0284C7), Color(0xFF0F766E)];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: gradient.first.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isDelivered ? Icons.check_circle_rounded : Icons.local_shipping_rounded,
                          color: Colors.white,
                          size: 13,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            res.latestStatus.toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.3),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (res.serviceType != null && res.serviceType!.trim().isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    res.serviceType!,
                    style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Asal Pengiriman', style: TextStyle(fontSize: 10, color: Colors.white.withValues(alpha: 0.78))),
                    const SizedBox(height: 2),
                    Text(
                      originLabel,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.white),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (senderSub != null)
                      Text(senderSub, style: TextStyle(fontSize: 9.5, color: Colors.white.withValues(alpha: 0.82)), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: _AnimatedRouteLine(controller: _pulseCtrl, isDelivered: isDelivered),
              ),
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(destCaption, style: TextStyle(fontSize: 10, color: Colors.white.withValues(alpha: 0.78))),
                    const SizedBox(height: 2),
                    Text(
                      destLabel,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Colors.white),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                    ),
                    if (destSub != null)
                      Text(destSub, style: TextStyle(fontSize: 9.5, color: Colors.white.withValues(alpha: 0.82)), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.right),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(Icons.schedule_rounded, size: 13, color: Colors.white.withValues(alpha: 0.88)),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'Update terakhir: ${_formatUpdatedAt(res.fetchedAt)}',
                    style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.92)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (res.packageCount != null)
                  Text('${res.packageCount} Koli', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white)),
                if (res.packageCount != null && res.weight != null)
                  Text(' • ', style: TextStyle(color: Colors.white.withValues(alpha: 0.7))),
                if (res.weight != null)
                  Text('${res.weight} Kg', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Colors.white)),
                const SizedBox(width: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () {
                    final text = 'Status Paket ${res.courierName}\n'
                        'Resi: ${res.waybillNo}\n'
                        'Status: ${res.latestStatus}\n'
                        'Update: ${_formatUpdatedAt(res.fetchedAt)}';
                    Clipboard.setData(ClipboardData(text: text));
                    AppToast.showSuccess(context, 'Status resi disalin untuk dibagikan');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.20), borderRadius: BorderRadius.circular(6)),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.share_outlined, size: 11.5, color: Colors.white),
                      SizedBox(width: 3),
                      Text('Salin', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: Colors.white)),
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
}

class _AnimatedRouteLine extends StatelessWidget {
  final AnimationController controller;
  final bool isDelivered;

  const _AnimatedRouteLine({required this.controller, required this.isDelivered});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 22,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final travel = (constraints.maxWidth - 16).clamp(0.0, 120.0);
          return Stack(
            alignment: Alignment.center,
            children: [
              Row(
                children: [
                  Container(width: 5, height: 5, decoration: const BoxDecoration(color: Colors.white70, shape: BoxShape.circle)),
                  Expanded(child: Container(height: 1.5, color: Colors.white.withValues(alpha: 0.35))),
                  Container(width: 5, height: 5, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
                ],
              ),
              if (!isDelivered)
                AnimatedBuilder(
                  animation: controller,
                  builder: (_, _) {
                    final offset = (Curves.easeInOut.transform(controller.value) * travel) - (travel / 2);
                    return Transform.translate(
                      offset: Offset(offset, -1),
                      child: const Icon(Icons.local_shipping_rounded, size: 14, color: Colors.white),
                    );
                  },
                )
              else
                const Icon(Icons.verified_rounded, size: 14, color: Colors.white),
            ],
          );
        },
      ),
    );
  }
}
