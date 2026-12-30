import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/purchase/data/services/shipment_city_geocoder.dart';
import 'package:tokona/features/purchase/domain/models/shipment_tracking_result.dart';
import 'package:tokona/features/purchase/presentation/utils/route_map_helper.dart';
import 'package:tokona/features/purchase/presentation/widgets/shipment_route_map_painter.dart';

class ShipmentFullRouteMapSheet extends StatefulWidget {
  final ShipmentTrackingResult result;
  final List<RouteWaypoint> waypoints;
  final double progress;
  final bool isCargo;

  const ShipmentFullRouteMapSheet({super.key, required this.result, required this.waypoints, required this.progress, required this.isCargo});

  static Future<void> show(BuildContext context, {required ShipmentTrackingResult result, required List<RouteWaypoint> waypoints, required double progress, required bool isCargo}) =>
      showModalBottomSheet(context: context, isScrollControlled: true, useSafeArea: true, backgroundColor: Colors.transparent, builder: (_) => ShipmentFullRouteMapSheet(result: result, waypoints: waypoints, progress: progress, isCargo: isCargo));

  @override
  State<ShipmentFullRouteMapSheet> createState() => _ShipmentFullRouteMapSheetState();
}

class _ShipmentFullRouteMapSheetState extends State<ShipmentFullRouteMapSheet> with SingleTickerProviderStateMixin {
  final MapController _mapCtrl = MapController();
  final TransformationController _vecCtrl = TransformationController();
  late final AnimationController _driveCtrl;
  bool _useRealMap = true, _loadingGeo = true, _tileErrorFallback = false, _playing = true;
  List<GeoRouteStop> _geoStops = const [];
  List<LatLng> _roadPoly = const [];

  @override
  void initState() {
    super.initState();
    _playing = !widget.result.isDelivered;
    _driveCtrl = AnimationController(vsync: this, duration: Duration(milliseconds: widget.result.isDelivered ? 3200 : 7000));
    _loadGeoStops();
  }

  @override
  void dispose() {
    _driveCtrl.dispose();
    _vecCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadGeoStops() async {
    final stops = await ShipmentCityGeocoder.resolveRouteStops(widget.result);
    if (!mounted) return;
    final initialPts = stops.map((s) => s.point).toList();
    setState(() {
      _geoStops = stops;
      _roadPoly = initialPts.length >= 2 ? RouteMapHelper.buildCurvedRoute(initialPts) : initialPts;
      _loadingGeo = false;
    });
    if (widget.result.isDelivered) {
      _driveCtrl.forward(from: 0);
    } else if (_playing) {
      _driveCtrl.repeat();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _fitBounds());
    if (initialPts.length >= 2) {
      final road = await RouteMapHelper.fetchRoadRoute(initialPts);
      if (!mounted || road.length < 2) return;
      setState(() => _roadPoly = road);
    }
  }

  void _togglePlay() {
    if (widget.result.isDelivered) { _driveCtrl.forward(from: 0); return; }
    setState(() => _playing = !_playing);
    _playing ? _driveCtrl.repeat() : _driveCtrl.stop();
  }

  void _fitBounds() {
    if (!_useRealMap || _geoStops.isEmpty) return;
    if (_geoStops.length == 1) {
      _mapCtrl.move(_geoStops.first.point, 12);
      return;
    }
    final pts = _roadPoly.length >= 2 ? _roadPoly : _geoStops.map((s) => s.point).toList();
    _mapCtrl.fitCamera(CameraFit.bounds(bounds: LatLngBounds.fromPoints(pts), padding: const EdgeInsets.all(48)));
  }

  void _zoomBy(double delta) => _mapCtrl.move(_mapCtrl.camera.center, (_mapCtrl.camera.zoom + delta).clamp(4.0, 17.0));

  void _onTileError() {
    if (_tileErrorFallback || !mounted) return;
    setState(() { _tileErrorFallback = true; _useRealMap = false; });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textMain = isDark ? Colors.white : AppColors.textPrimary;
    final textMuted = isDark ? const Color(0xFF94A3B8) : AppColors.textMuted;
    final activeColor = widget.result.isDelivered ? const Color(0xFF10B981) : const Color(0xFF0284C7);
    final metrics = RouteMapHelper.estimateMetrics(_geoStops, isCargo: widget.isCargo, isDelivered: widget.result.isDelivered);

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      decoration: BoxDecoration(color: isDark ? const Color(0xFF0F172A) : Colors.white, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
      child: Column(
        children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 12, 8, 8), child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Peta Rute Pengiriman', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: textMain)),
              Text('${widget.result.courierName} • ${widget.result.waybillNo}', style: TextStyle(fontSize: 11, color: textMuted), maxLines: 1, overflow: TextOverflow.ellipsis),
            ])),
            IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close_rounded, color: textMuted)),
          ])),
          Padding(padding: const EdgeInsets.fromLTRB(14, 0, 14, 8), child: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              _modeBtn('Peta Asli', Icons.public_rounded, _useRealMap, () => setState(() { _tileErrorFallback = false; _useRealMap = true; }), isDark),
              _modeBtn('Peta Skema', Icons.route_rounded, !_useRealMap, () => setState(() => _useRealMap = false), isDark),
            ]),
          )),
          if (metrics != null || _tileErrorFallback)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
              child: Row(children: [
                if (metrics != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(color: activeColor.withValues(alpha: isDark ? 0.20 : 0.10), borderRadius: BorderRadius.circular(8)),
                    child: Text('${metrics.distanceLabel} • ${metrics.etaLabel}', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: activeColor)),
                  ),
                if (_tileErrorFallback) ...[
                  const SizedBox(width: 6),
                  Expanded(child: Text('Offline • menampilkan Peta Skema', style: TextStyle(fontSize: 10, color: textMuted), maxLines: 1, overflow: TextOverflow.ellipsis)),
                ],
              ]),
            ),
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ClipRRect(borderRadius: BorderRadius.circular(18), child: _useRealMap ? _buildRealMap(isDark, activeColor) : _buildVectorMap(isDark, activeColor)),
            ),
          ),
          Expanded(
            flex: 2,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              itemCount: _useRealMap && _geoStops.isNotEmpty ? _geoStops.length : widget.waypoints.length,
              itemBuilder: (_, idx) {
                if (_useRealMap && _geoStops.isNotEmpty) {
                  final s = _geoStops[idx];
                  return InkWell(
                    onTap: () => _mapCtrl.move(s.point, 12),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4), child: Row(children: [
                      Icon(s.isCurrent ? Icons.my_location_rounded : Icons.location_on_outlined, size: 16, color: s.isCurrent ? activeColor : textMuted),
                      const SizedBox(width: 8),
                      Expanded(child: Text(s.label, style: TextStyle(fontSize: 12, fontWeight: s.isCurrent ? FontWeight.w800 : FontWeight.w600, color: textMain), maxLines: 1, overflow: TextOverflow.ellipsis)),
                      if (s.time != null && s.time!.isNotEmpty) Text(s.time!, style: TextStyle(fontSize: 10, color: textMuted)),
                    ])),
                  );
                }
                final wp = widget.waypoints[idx];
                return Padding(padding: const EdgeInsets.only(bottom: 9), child: Row(children: [
                  Icon(wp.reached ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 16, color: wp.reached ? const Color(0xFF10B981) : textMuted),
                  const SizedBox(width: 8),
                  Expanded(child: Text(wp.label, style: TextStyle(fontSize: 12, fontWeight: wp.isCurrent ? FontWeight.w800 : FontWeight.w600, color: textMain), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  if (wp.time != null && wp.time!.isNotEmpty) Text(wp.time!, style: TextStyle(fontSize: 10, color: textMuted)),
                ]));
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeBtn(String label, IconData icon, bool active, VoidCallback onTap, bool isDark) => Expanded(
        child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(9), child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(color: active ? (isDark ? const Color(0xFF0F172A) : Colors.white) : Colors.transparent, borderRadius: BorderRadius.circular(9)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 14, color: active ? AppColors.primary : (isDark ? const Color(0xFF94A3B8) : AppColors.textMuted)),
            const SizedBox(width: 5),
            Text(label, style: TextStyle(fontSize: 11.5, fontWeight: active ? FontWeight.w800 : FontWeight.w600, color: active ? (isDark ? Colors.white : AppColors.textPrimary) : (isDark ? const Color(0xFF94A3B8) : AppColors.textMuted))),
          ]),
        )),
      );

  Widget _buildRealMap(bool isDark, Color activeColor) {
    if (_loadingGeo) {
      return Container(color: isDark ? const Color(0xFF0B1220) : const Color(0xFFEAF2EE), child: const Center(child: CircularProgressIndicator(color: AppColors.primary)));
    }
    final poly = _roadPoly.length >= 2 ? _roadPoly : _geoStops.map((s) => s.point).toList();
    return Stack(children: [
      FlutterMap(
        mapController: _mapCtrl,
        options: MapOptions(initialCenter: poly.isNotEmpty ? poly.last : const LatLng(-6.2088, 106.8456), initialZoom: _geoStops.length > 1 ? 8 : 12, minZoom: 4, maxZoom: 17),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.tokona.app.tokona',
            keepBuffer: 2,
            panBuffer: 1,
            errorTileCallback: (_, _, _) => _onTileError(),
            tileBuilder: isDark ? (_, w, _) => ColorFiltered(colorFilter: const ColorFilter.matrix([-0.9, 0, 0, 0, 235, 0, -0.9, 0, 0, 235, 0, 0, -0.85, 0, 240, 0, 0, 0, 1, 0]), child: w) : null,
          ),
          if (poly.length >= 2)
            PolylineLayer(polylines: [
              Polyline(points: poly, color: activeColor.withValues(alpha: 0.30), strokeWidth: 11),
              Polyline(points: poly, color: activeColor, strokeWidth: 5.5),
            ]),
          MarkerLayer(markers: _geoStops.map((s) => Marker(point: s.point, width: 110, height: 44, child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: (isDark ? const Color(0xFF0F172A) : Colors.white).withValues(alpha: 0.94), borderRadius: BorderRadius.circular(6), border: Border.all(color: activeColor.withValues(alpha: 0.55))), child: Text(s.label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: isDark ? Colors.white : const Color(0xFF0F172A)), maxLines: 1, overflow: TextOverflow.ellipsis)),
            const SizedBox(height: 2),
            Container(width: 12, height: 12, decoration: BoxDecoration(color: s.isCurrent ? activeColor : const Color(0xFF475569), shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2))),
          ]))).toList()),
          AnimatedBuilder(animation: _driveCtrl, builder: (_, _) {
            final p = RouteMapHelper.stopAndGoProgress(_driveCtrl.value, _geoStops.length, 1.0);
            final vehiclePos = RouteMapHelper.interpolatePolyline(poly, p);
            final heading = widget.result.isDelivered ? 0.0 : RouteMapHelper.headingAtPolyline(poly, p);
            return MarkerLayer(markers: [Marker(point: vehiclePos, width: 48, height: 48, child: Stack(alignment: Alignment.center, children: [
              Container(width: 44, height: 44, decoration: BoxDecoration(color: activeColor.withValues(alpha: 0.22), shape: BoxShape.circle)),
              Transform.rotate(angle: heading, child: Container(width: 32, height: 32, decoration: BoxDecoration(color: activeColor, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5), boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 2))]), child: Icon(widget.result.isDelivered ? Icons.check_rounded : (widget.isCargo ? Icons.local_shipping_rounded : Icons.two_wheeler_rounded), color: Colors.white, size: 16))),
            ]))]);
          }),
        ],
      ),
      if (_geoStops.isNotEmpty)
        Positioned(left: 10, top: 10, child: AnimatedBuilder(
          animation: _driveCtrl,
          builder: (_, _) {
            final p = RouteMapHelper.stopAndGoProgress(_driveCtrl.value, _geoStops.length, 1.0);
            final liveLabel = _geoStops[(p * (_geoStops.length - 1)).round().clamp(0, _geoStops.length - 1)].label;
            return Container(
              constraints: const BoxConstraints(maxWidth: 230),
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(color: (isDark ? const Color(0xFF0F172A) : Colors.white).withValues(alpha: 0.94), borderRadius: BorderRadius.circular(10), border: Border.all(color: activeColor.withValues(alpha: 0.45)), boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)]),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(widget.result.isDelivered ? Icons.check_circle_rounded : (widget.isCargo ? Icons.local_shipping_rounded : Icons.two_wheeler_rounded), size: 13, color: activeColor),
                const SizedBox(width: 5),
                Flexible(child: Text(widget.result.isDelivered ? 'Tiba: $liveLabel' : 'Melintas: $liveLabel', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: isDark ? Colors.white : AppColors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis)),
              ]),
            );
          },
        )),
      Positioned(right: 10, bottom: 10, child: Column(children: [
        _ctrlBtn(widget.result.isDelivered ? Icons.replay_rounded : (_playing ? Icons.pause_rounded : Icons.play_arrow_rounded), _togglePlay, isDark),
        const SizedBox(height: 6),
        _ctrlBtn(Icons.add_rounded, () => _zoomBy(1), isDark),
        const SizedBox(height: 6),
        _ctrlBtn(Icons.remove_rounded, () => _zoomBy(-1), isDark),
        const SizedBox(height: 6),
        _ctrlBtn(Icons.fit_screen_rounded, _fitBounds, isDark),
      ])),
    ]);
  }

  Widget _buildVectorMap(bool isDark, Color activeColor) => Stack(children: [
        InteractiveViewer(
          transformationController: _vecCtrl,
          minScale: 1.0,
          maxScale: 3.5,
          child: LayoutBuilder(builder: (_, box) {
            final size = Size(box.maxWidth, box.maxHeight);
            return AnimatedBuilder(
              animation: _driveCtrl,
              builder: (_, _) {
                final animP = RouteMapHelper.stopAndGoProgress(_driveCtrl.value, widget.waypoints.length, widget.progress);
                final pos = ShipmentRouteMapPainter.pointAt(size, animP);
                return Stack(children: [
                  CustomPaint(size: size, painter: ShipmentRouteMapPainter(isDark: isDark, isDelivered: widget.result.isDelivered, progress: animP, waypoints: widget.waypoints, showLabels: true)),
                  Positioned(left: pos.dx - 16, top: pos.dy - 16, child: Container(width: 32, height: 32, decoration: BoxDecoration(color: activeColor, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2.5)), child: Icon(widget.result.isDelivered ? Icons.check_rounded : (widget.isCargo ? Icons.local_shipping_rounded : Icons.two_wheeler_rounded), color: Colors.white, size: 16))),
                ]);
              },
            );
          }),
        ),
        Positioned(right: 10, bottom: 10, child: _ctrlBtn(Icons.fit_screen_rounded, () => _vecCtrl.value = Matrix4.identity(), isDark)),
      ]);

  Widget _ctrlBtn(IconData icon, VoidCallback onTap, bool isDark) => Material(
        color: (isDark ? const Color(0xFF0F172A) : Colors.white).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(10),
        elevation: 2,
        child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(10), child: SizedBox(width: 36, height: 36, child: Icon(icon, size: 18, color: isDark ? Colors.white : AppColors.textPrimary))),
      );
}
