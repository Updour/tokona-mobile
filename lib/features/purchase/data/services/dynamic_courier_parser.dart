import 'dart:convert';
import 'package:tokona/features/purchase/domain/models/courier_config_model.dart';
import 'package:tokona/features/purchase/domain/models/shipment_tracking_result.dart';

class DynamicCourierParser {
  DynamicCourierParser._();

  static ShipmentTrackingResult parse({
    required CourierConfigModel config,
    required String waybillNo,
    required dynamic decoded,
  }) {
    switch (config.responseFormat) {
      case 'jt_cargo':
        return _parseJtCargo(config.name, waybillNo, decoded);
      case 'jt_express':
        return _parseJtExpress(config.name, waybillNo, decoded);
      case 'spx':
        return _parseSpx(config.name, waybillNo, decoded);
      case 'anteraja':
        return _parseAnteraja(config.name, waybillNo, decoded);
      default:
        return _parseGeneric(config, waybillNo, decoded);
    }
  }

  static bool _isDeliveredStatus(String status) {
    final lower = status.toLowerCase();
    return lower.contains('terima') ||
        lower.contains('delivered') ||
        lower.contains('selesai');
  }

  static ShipmentTrackingResult _parseJtCargo(String courier, String waybillNo, dynamic decoded) {
    if (decoded is! Map<String, dynamic>) {
      return ShipmentTrackingResult.failure(waybillNo, 'Format respon kurir tidak valid', courier: courier);
    }
    final list = decoded['data'] as List<dynamic>? ?? [];
    if (decoded['succ'] != true || list.isEmpty) {
      return ShipmentTrackingResult.failure(
        waybillNo,
        decoded['msg']?.toString() ?? 'Data resi tidak ditemukan',
        courier: courier,
      );
    }

    final pkg = list.first as Map<String, dynamic>;
    final rawDetails = pkg['details'] as List<dynamic>? ?? [];
    final timeline = rawDetails
        .whereType<Map<String, dynamic>>()
        .map(TrackingTimelinePoint.fromJson)
        .toList();

    final latest = timeline.isNotEmpty ? timeline.first.statusName : 'Dalam Pengiriman';
    final proofPhotos = <String>[
      for (final t in timeline) ...t.proofPhotos,
    ];

    return ShipmentTrackingResult(
      isSuccess: true,
      waybillNo: waybillNo,
      courierName: courier,
      serviceType: pkg['expressTypeName']?.toString(),
      weight: (pkg['packageTotalWeight'] as num?)?.toDouble(),
      packageCount: pkg['packageNumber'] as int?,
      originCity: pkg['senderCityName']?.toString(),
      destinationCity: pkg['receiverCityName']?.toString(),
      latestStatus: latest,
      isDelivered: _isDeliveredStatus(latest),
      timeline: timeline,
      proofPhotos: proofPhotos,
      fetchedAt: DateTime.now(),
    );
  }

  static ShipmentTrackingResult _parseJtExpress(String courier, String waybillNo, dynamic decoded) {
    if (decoded is! Map<String, dynamic>) {
      return ShipmentTrackingResult.failure(waybillNo, 'Format respon J&T Express tidak valid', courier: courier);
    }
    final list = decoded['data'] as List<dynamic>? ?? [];
    if (decoded['success'] != true || list.isEmpty) {
      return ShipmentTrackingResult.failure(
        waybillNo,
        decoded['desc']?.toString() ?? 'Data resi J&T Express tidak ditemukan',
        courier: courier,
      );
    }

    final rawDetails = (list.first as Map<String, dynamic>)['details'] as List<dynamic>? ?? [];
    final timeline = rawDetails
        .whereType<Map<String, dynamic>>()
        .map(TrackingTimelinePoint.fromJson)
        .toList();
    final latest = timeline.isNotEmpty ? timeline.first.statusName : 'Dalam Pengiriman';

    return ShipmentTrackingResult(
      isSuccess: true,
      waybillNo: waybillNo,
      courierName: courier,
      latestStatus: latest,
      isDelivered: _isDeliveredStatus(latest),
      timeline: timeline,
      fetchedAt: DateTime.now(),
    );
  }

  static ShipmentTrackingResult _parseSpx(String courier, String waybillNo, dynamic decoded) {
    if (decoded is! Map<String, dynamic>) {
      return ShipmentTrackingResult.failure(waybillNo, 'Format respon SPX tidak valid', courier: courier);
    }
    final slsInfo = (decoded['data'] as Map<String, dynamic>?)?['sls_tracking_info'] as Map<String, dynamic>?;
    final rawRecords = slsInfo?['records'] as List<dynamic>? ?? [];
    if (decoded['retcode'] != 0 || rawRecords.isEmpty) {
      return ShipmentTrackingResult.failure(
        waybillNo,
        decoded['message']?.toString() ?? 'Data resi SPX tidak ditemukan',
        courier: courier,
      );
    }

    final timeline = rawRecords.whereType<Map<String, dynamic>>().map((m) {
      final ts = (m['actual_time'] as num?)?.toInt() ?? 0;
      final dt = ts > 0 ? DateTime.fromMillisecondsSinceEpoch(ts * 1000) : DateTime.now();
      final scanTime =
          '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      final curLoc = (m['current_location'] as Map<String, dynamic>?)?['location_name']?.toString();
      final nextLoc = (m['next_location'] as Map<String, dynamic>?)?['location_name']?.toString();
      final epod = m['epod']?.toString() ?? '';
      return TrackingTimelinePoint(
        scanTime: scanTime,
        statusName: m['milestone_name']?.toString() ?? m['tracking_name']?.toString() ?? 'Update',
        description: m['buyer_description']?.toString() ?? m['description']?.toString() ?? '',
        location: (curLoc != null && curLoc.isNotEmpty) ? curLoc : null,
        nextStop: (nextLoc != null && nextLoc.isNotEmpty) ? nextLoc : null,
        proofPhotos: epod.isNotEmpty ? [epod] : const [],
      );
    }).toList();

    final latest = timeline.isNotEmpty ? timeline.first.statusName : 'Dalam Pengiriman';
    return ShipmentTrackingResult(
      isSuccess: true,
      waybillNo: waybillNo,
      courierName: courier,
      latestStatus: latest,
      isDelivered: _isDeliveredStatus(latest),
      timeline: timeline,
      fetchedAt: DateTime.now(),
    );
  }

  static Map<String, dynamic>? _unwrapAnterajaRoot(dynamic decoded) {
    final target = (decoded is List && decoded.isNotEmpty) ? decoded.first : decoded;
    if (target is Map<String, dynamic>) return target;
    if (target is String && target.trim().isNotEmpty) {
      try {
        final inner = jsonDecode(target);
        if (inner is Map<String, dynamic>) return inner;
      } catch (_) {}
    }
    return null;
  }

  static ShipmentTrackingResult _parseAnteraja(String courier, String waybillNo, dynamic decoded) {
    final root = _unwrapAnterajaRoot(decoded);
    if (root == null) {
      return ShipmentTrackingResult.failure(waybillNo, 'Format respon Anteraja tidak valid', courier: courier);
    }
    final detail = root['detail'] as Map<String, dynamic>?;
    final historyList = root['history'] as List<dynamic>? ?? [];
    if (historyList.isEmpty) {
      final err = root['message']?.toString() ??
          root['error']?.toString() ??
          'Data resi Anteraja tidak ditemukan atau kode captcha salah';
      return ShipmentTrackingResult.failure(waybillNo, err, courier: courier);
    }

    final timeline = <TrackingTimelinePoint>[];
    for (final entry in historyList.whereType<Map<String, dynamic>>()) {
      final nestedData = entry['data'];
      if (nestedData is List) {
        final dateLabel = entry['convertedDate']?.toString() ?? entry['newdate']?.toString() ?? '';
        for (final item in nestedData.whereType<Map<String, dynamic>>()) {
          timeline.add(_anterajaPoint(item, fallbackDate: dateLabel));
        }
      } else {
        timeline.add(_anterajaPoint(entry));
      }
    }

    final latest = root['latest_update']?.toString() ?? (timeline.isNotEmpty ? timeline.first.description : 'Dalam Pengiriman');
    String? cleanLabel(Object? raw) { final s = raw?.toString().trim() ?? ''; return (s.isEmpty || s.contains('***')) ? null : s; }
    return ShipmentTrackingResult(
      isSuccess: true,
      waybillNo: waybillNo,
      courierName: courier,
      serviceType: detail?['service_code']?.toString(),
      originCity: cleanLabel((detail?['sender'] as Map<String, dynamic>?)?['name']),
      destinationCity: cleanLabel((detail?['receiver'] as Map<String, dynamic>?)?['name']),
      latestStatus: latest,
      isDelivered: _isDeliveredStatus(latest),
      timeline: timeline,
      fetchedAt: DateTime.now(),
    );
  }

  static TrackingTimelinePoint _anterajaPoint(Map<String, dynamic> item, {String fallbackDate = ''}) {
    final msg = item['message'];
    final desc = msg is Map<String, dynamic> ? (msg['id'] ?? msg['en'] ?? '').toString() : msg?.toString() ?? '';
    final ts = item['timestamp']?.toString() ?? '';
    return TrackingTimelinePoint(
      scanTime: ts.isNotEmpty ? ts : '$fallbackDate ${item['date_time'] ?? ''}'.trim(),
      statusName: desc.isNotEmpty ? 'Update Pengiriman' : 'Status',
      description: desc,
    );
  }

  static ShipmentTrackingResult _parseGeneric(
    CourierConfigModel config,
    String waybillNo,
    dynamic decoded,
  ) {
    final map = config.mapping;
    if (map == null) {
      return ShipmentTrackingResult.failure(
        waybillNo,
        'Konfigurasi mapping JSON untuk ${config.name} belum lengkap',
        courier: config.name,
      );
    }

    if (map.successPath != null) {
      final actual = _readPath(decoded, map.successPath!);
      if (map.successValue != null && actual?.toString() != map.successValue.toString()) {
        final err = map.errorPath != null ? _readPath(decoded, map.errorPath!)?.toString() : null;
        return ShipmentTrackingResult.failure(
          waybillNo,
          err ?? 'Data resi ${config.name} tidak ditemukan',
          courier: config.name,
        );
      }
    }

    final rawList = _readPath(decoded, map.timelinePath);
    if (rawList is! List || rawList.isEmpty) {
      final err = map.errorPath != null ? _readPath(decoded, map.errorPath!)?.toString() : null;
      return ShipmentTrackingResult.failure(
        waybillNo,
        err ?? 'Riwayat tracking ${config.name} belum tersedia',
        courier: config.name,
      );
    }

    final timeline = rawList.whereType<Map<String, dynamic>>().map((item) {
      final photoVal = map.proofPhotoPath != null ? _readPath(item, map.proofPhotoPath!) : null;
      final photos = photoVal is List
          ? photoVal.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
          : (photoVal != null && photoVal.toString().isNotEmpty ? [photoVal.toString()] : const <String>[]);

      return TrackingTimelinePoint(
        scanTime: _readPath(item, map.timePath)?.toString() ?? '',
        statusName: _readPath(item, map.statusPath)?.toString() ?? 'Update',
        description: _readPath(item, map.descPath)?.toString() ?? '',
        location: map.locationPath != null ? _readPath(item, map.locationPath!)?.toString() : null,
        proofPhotos: photos,
      );
    }).toList();

    final latest = timeline.isNotEmpty ? timeline.first.statusName : 'Dalam Pengiriman';
    return ShipmentTrackingResult(
      isSuccess: true,
      waybillNo: waybillNo,
      courierName: config.name,
      serviceType: map.servicePath != null ? _readPath(decoded, map.servicePath!)?.toString() : null,
      originCity: map.originPath != null ? _readPath(decoded, map.originPath!)?.toString() : null,
      destinationCity: map.destinationPath != null ? _readPath(decoded, map.destinationPath!)?.toString() : null,
      latestStatus: latest,
      isDelivered: _isDeliveredStatus(latest),
      timeline: timeline,
      fetchedAt: DateTime.now(),
    );
  }

  static dynamic _readPath(dynamic root, String path) {
    dynamic current = root;
    for (final segment in path.split('.')) {
      if (current == null) return null;
      final index = int.tryParse(segment);
      if (current is List && index != null && index >= 0 && index < current.length) {
        current = current[index];
      } else if (current is Map && current.containsKey(segment)) {
        current = current[segment];
      } else {
        return null;
      }
    }
    return current;
  }
}
