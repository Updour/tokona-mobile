import 'dart:convert';

class CourierResponseMapping {
  final String? successPath;
  final dynamic successValue;
  final String? errorPath;
  final String timelinePath;
  final String timePath;
  final String statusPath;
  final String descPath;
  final String? locationPath;
  final String? originPath;
  final String? destinationPath;
  final String? servicePath;
  final String? proofPhotoPath;

  const CourierResponseMapping({
    this.successPath,
    this.successValue,
    this.errorPath,
    required this.timelinePath,
    required this.timePath,
    required this.statusPath,
    required this.descPath,
    this.locationPath,
    this.originPath,
    this.destinationPath,
    this.servicePath,
    this.proofPhotoPath,
  });

  factory CourierResponseMapping.fromJson(Map<String, dynamic> json) {
    return CourierResponseMapping(
      successPath: json['success_path']?.toString(),
      successValue: json['success_value'],
      errorPath: json['error_path']?.toString(),
      timelinePath: json['timeline_path']?.toString() ?? 'data',
      timePath: json['time_path']?.toString() ?? 'time',
      statusPath: json['status_path']?.toString() ?? 'status',
      descPath: json['desc_path']?.toString() ?? 'description',
      locationPath: json['location_path']?.toString(),
      originPath: json['origin_path']?.toString(),
      destinationPath: json['destination_path']?.toString(),
      servicePath: json['service_path']?.toString(),
      proofPhotoPath: json['proof_photo_path']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        if (successPath != null) 'success_path': successPath,
        if (successValue != null) 'success_value': successValue,
        if (errorPath != null) 'error_path': errorPath,
        'timeline_path': timelinePath,
        'time_path': timePath,
        'status_path': statusPath,
        'desc_path': descPath,
        if (locationPath != null) 'location_path': locationPath,
        if (originPath != null) 'origin_path': originPath,
        if (destinationPath != null) 'destination_path': destinationPath,
        if (servicePath != null) 'service_path': servicePath,
        if (proofPhotoPath != null) 'proof_photo_path': proofPhotoPath,
      };
}

class CourierConfigModel {
  final String id;
  final String name;
  final List<String> prefixes;
  final String urlTemplate;
  final String method;
  final String contentType;
  final Map<String, String> headers;
  final String? bodyTemplate;
  final bool requiresPhoneSuffix;
  final bool requiresCaptcha;
  final String? captchaReloadUrlTemplate;
  final String responseFormat;
  final CourierResponseMapping? mapping;
  final bool enabled;
  final int sortOrder;

  const CourierConfigModel({
    required this.id,
    required this.name,
    this.prefixes = const [],
    required this.urlTemplate,
    this.method = 'GET',
    this.contentType = 'json',
    this.headers = const {},
    this.bodyTemplate,
    this.requiresPhoneSuffix = false,
    this.requiresCaptcha = false,
    this.captchaReloadUrlTemplate,
    this.responseFormat = 'generic',
    this.mapping,
    this.enabled = true,
    this.sortOrder = 0,
  });

  bool matchesWaybill(String waybillNo) {
    final upper = waybillNo.trim().toUpperCase();
    if (upper.isEmpty) return false;
    return prefixes.any((p) => p.trim().isNotEmpty && upper.startsWith(p.trim().toUpperCase()));
  }

  factory CourierConfigModel.fromJson(Map<String, dynamic> json) {
    final rawPrefixes = json['prefixes'] as List<dynamic>? ?? [];
    final rawHeaders = json['headers'] as Map<String, dynamic>? ?? {};
    final rawMapping = json['mapping'];

    return CourierConfigModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      prefixes: rawPrefixes.map((e) => e.toString()).where((e) => e.isNotEmpty).toList(),
      urlTemplate: json['url_template']?.toString() ?? '',
      method: (json['method']?.toString() ?? 'GET').toUpperCase(),
      contentType: (json['content_type']?.toString() ?? 'json').toLowerCase(),
      headers: rawHeaders.map((k, v) => MapEntry(k, v.toString())),
      bodyTemplate: json['body_template']?.toString(),
      requiresPhoneSuffix: json['requires_phone_suffix'] == true,
      requiresCaptcha: json['requires_captcha'] == true,
      captchaReloadUrlTemplate: json['captcha_reload_url_template']?.toString(),
      responseFormat: json['response_format']?.toString() ?? 'generic',
      mapping: rawMapping is Map<String, dynamic> ? CourierResponseMapping.fromJson(rawMapping) : null,
      enabled: json['enabled'] != false,
      sortOrder: (json['sort_order'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'prefixes': prefixes,
        'url_template': urlTemplate,
        'method': method,
        'content_type': contentType,
        'headers': headers,
        if (bodyTemplate != null) 'body_template': bodyTemplate,
        'requires_phone_suffix': requiresPhoneSuffix,
        'requires_captcha': requiresCaptcha,
        if (captchaReloadUrlTemplate != null) 'captcha_reload_url_template': captchaReloadUrlTemplate,
        'response_format': responseFormat,
        if (mapping != null) 'mapping': mapping!.toJson(),
        'enabled': enabled,
        'sort_order': sortOrder,
      };

  static String encodeList(List<CourierConfigModel> list) =>
      jsonEncode(list.map((e) => e.toJson()).toList());

  static List<CourierConfigModel> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(CourierConfigModel.fromJson)
        .where((c) => c.id.isNotEmpty && c.name.isNotEmpty)
        .toList();
  }

  static const List<CourierConfigModel> defaultConfigs = [
    CourierConfigModel(
      id: 'jt_cargo',
      name: 'J&T Cargo',
      prefixes: ['200'],
      urlTemplate: 'https://office.jtcargo.co.id/official/waybill/trackingCustomerByWaybillNo',
      method: 'POST',
      contentType: 'json',
      headers: {
        'Content-Type': 'application/json;charset=UTF-8',
        'language': 'ID',
        'Origin': 'https://www.jtcargo.id',
        'Referer': 'https://www.jtcargo.id/',
      },
      bodyTemplate: '{"waybillNo":"{waybill}"}',
      responseFormat: 'jt_cargo',
      sortOrder: 1,
    ),
    CourierConfigModel(
      id: 'jt_express',
      name: 'J&T Express',
      prefixes: ['JY', 'JP', 'JT'],
      urlTemplate: 'https://www.jet.co.id/index/router/index.html',
      method: 'POST',
      contentType: 'form',
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded',
        'Origin': 'https://www.jet.co.id',
        'Referer': 'https://www.jet.co.id/track',
        'User-Agent': 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36',
      },
      bodyTemplate:
          'method=query%2FfindTrack&data%5Bbillcode%5D={waybill}&data%5Blang%5D=en&data%5Bsource%5D=3&data%5Bphone%5D={phone}&data%5Btype%5D=1&pId=cf50f85ee4e726098584c5461731f515&pst=55f6131ee02e29387b46e8025547039c',
      requiresPhoneSuffix: true,
      responseFormat: 'jt_express',
      sortOrder: 2,
    ),
    CourierConfigModel(
      id: 'spx_express',
      name: 'SPX Express',
      prefixes: ['SPX'],
      urlTemplate:
          'https://spx.co.id/shipment/order/open/order/get_order_info?spx_tn={waybill}&language_code=id',
      method: 'GET',
      headers: {
        'Accept': 'application/json',
        'User-Agent': 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36',
      },
      responseFormat: 'spx',
      sortOrder: 3,
    ),
    CourierConfigModel(
      id: 'anteraja',
      name: 'Anteraja',
      prefixes: ['1100', '1000'],
      urlTemplate:
          'https://anteraja.id/api/trackparcel/getTrackStatus?captchaId={captchaId}&captchaAnswer={captchaAnswer}',
      method: 'POST',
      contentType: 'json',
      headers: {
        'Accept': 'application/json, text/plain, */*',
        'Content-Type': 'application/json',
        'Origin': 'https://anteraja.id',
        'Referer': 'https://anteraja.id/id/tracking',
        'verification-param': 'aamunthe',
        'User-Agent': 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36',
      },
      bodyTemplate: '[{"awb":"{waybill}"}]',
      requiresCaptcha: true,
      captchaReloadUrlTemplate: 'https://anteraja.id/api/api/captchaImg',
      responseFormat: 'anteraja',
      sortOrder: 4,
    ),
  ];
}
