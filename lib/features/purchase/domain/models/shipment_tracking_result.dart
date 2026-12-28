class TrackingTimelinePoint {
  final String scanTime;
  final String statusName;
  final String description;
  final String? location;
  final String? officerName;
  final String? contactPhone;
  final String? nextStop;
  final List<String> proofPhotos;

  const TrackingTimelinePoint({
    required this.scanTime,
    required this.statusName,
    required this.description,
    this.location,
    this.officerName,
    this.contactPhone,
    this.nextStop,
    this.proofPhotos = const [],
  });

  factory TrackingTimelinePoint.fromJson(Map<String, dynamic> json) {
    final rawPics = json['picUrl'] as List<dynamic>? ?? [];
    final photos = rawPics.map((p) => p.toString()).where((s) => s.isNotEmpty).toList();

    return TrackingTimelinePoint(
      scanTime: json['scanTime']?.toString() ?? '',
      statusName: json['status']?.toString() ?? json['scanTypeName']?.toString() ?? 'Update',
      description: json['customerTracking']?.toString() ?? '',
      location: json['scanNetworkCity']?.toString() ?? json['scanNetworkName']?.toString(),
      officerName: json['staffName']?.toString() ?? json['scanByName']?.toString(),
      contactPhone: json['staffContact']?.toString() ?? json['scanNetworkContact']?.toString(),
      nextStop: json['nextStopName']?.toString(),
      proofPhotos: photos,
    );
  }

  Map<String, dynamic> toJson() => {
        'scanTime': scanTime,
        'statusName': statusName,
        'description': description,
        if (location != null) 'location': location,
        if (officerName != null) 'officerName': officerName,
        if (contactPhone != null) 'contactPhone': contactPhone,
        if (nextStop != null) 'nextStop': nextStop,
        if (proofPhotos.isNotEmpty) 'proofPhotos': proofPhotos,
      };

  factory TrackingTimelinePoint.fromCacheJson(Map<String, dynamic> json) => TrackingTimelinePoint(
        scanTime: json['scanTime']?.toString() ?? '',
        statusName: json['statusName']?.toString() ?? 'Update',
        description: json['description']?.toString() ?? '',
        location: json['location']?.toString(),
        officerName: json['officerName']?.toString(),
        contactPhone: json['contactPhone']?.toString(),
        nextStop: json['nextStop']?.toString(),
        proofPhotos: (json['proofPhotos'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      );
}

class ShipmentTrackingResult {
  final bool isSuccess;
  final String waybillNo;
  final String courierName;
  final String? serviceType;
  final double? weight;
  final int? packageCount;
  final String? originCity;
  final String? destinationCity;
  final String latestStatus;
  final bool isDelivered;
  final List<TrackingTimelinePoint> timeline;
  final List<String> proofPhotos;
  final String? errorMessage;
  final DateTime fetchedAt;

  const ShipmentTrackingResult({
    required this.isSuccess,
    required this.waybillNo,
    this.courierName = 'J&T Cargo',
    this.serviceType,
    this.weight,
    this.packageCount,
    this.originCity,
    this.destinationCity,
    required this.latestStatus,
    this.isDelivered = false,
    this.timeline = const [],
    this.proofPhotos = const [],
    this.errorMessage,
    required this.fetchedAt,
  });

  factory ShipmentTrackingResult.failure(String waybill, String error, {String courier = 'J&T Cargo'}) {
    return ShipmentTrackingResult(
      isSuccess: false,
      waybillNo: waybill,
      courierName: courier,
      latestStatus: 'Gagal Memuat',
      errorMessage: error,
      fetchedAt: DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'isSuccess': isSuccess,
        'waybillNo': waybillNo,
        'courierName': courierName,
        if (serviceType != null) 'serviceType': serviceType,
        if (weight != null) 'weight': weight,
        if (packageCount != null) 'packageCount': packageCount,
        if (originCity != null) 'originCity': originCity,
        if (destinationCity != null) 'destinationCity': destinationCity,
        'latestStatus': latestStatus,
        'isDelivered': isDelivered,
        'timeline': timeline.map((e) => e.toJson()).toList(),
        if (proofPhotos.isNotEmpty) 'proofPhotos': proofPhotos,
        'fetchedAt': fetchedAt.toIso8601String(),
      };

  factory ShipmentTrackingResult.fromCacheJson(Map<String, dynamic> json) => ShipmentTrackingResult(
        isSuccess: json['isSuccess'] == true,
        waybillNo: json['waybillNo']?.toString() ?? '',
        courierName: json['courierName']?.toString() ?? '',
        serviceType: json['serviceType']?.toString(),
        weight: (json['weight'] as num?)?.toDouble(),
        packageCount: (json['packageCount'] as num?)?.toInt(),
        originCity: json['originCity']?.toString(),
        destinationCity: json['destinationCity']?.toString(),
        latestStatus: json['latestStatus']?.toString() ?? '',
        isDelivered: json['isDelivered'] == true,
        timeline: (json['timeline'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(TrackingTimelinePoint.fromCacheJson)
            .toList(),
        proofPhotos: (json['proofPhotos'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
        fetchedAt: DateTime.tryParse(json['fetchedAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

