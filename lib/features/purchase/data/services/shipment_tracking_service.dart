import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokona/features/purchase/data/services/courier_config_service.dart';
import 'package:tokona/features/purchase/data/services/dynamic_courier_parser.dart';
import 'package:tokona/features/purchase/domain/models/courier_config_model.dart';
import 'package:tokona/features/purchase/domain/models/shipment_tracking_result.dart';

class ShipmentTrackingService {
  static final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 12);

  static final Map<String, ShipmentTrackingResult> _cache = {};
  static const String _prefsPrefix = 'tracking_cache_';

  static Future<ShipmentTrackingResult?> getCachedResult({
    required String waybillNo,
    required String courierId,
  }) async {
    final cacheKey = '$courierId-${waybillNo.trim()}';
    final inMem = _cache[cacheKey];
    if (inMem != null && inMem.isSuccess) return inMem;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_prefsPrefix$cacheKey');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final parsed = ShipmentTrackingResult.fromCacheJson(decoded);
        if (parsed.isSuccess) {
          _cache[cacheKey] = parsed;
          return parsed;
        }
      }
    } catch (e) {
      debugPrint('[Tracking] Cache read error: $e');
    }
    return null;
  }

  static Future<void> _saveToCache(String cacheKey, ShipmentTrackingResult result) async {
    _cache[cacheKey] = result;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_prefsPrefix$cacheKey', jsonEncode(result.toJson()));
    } catch (e) {
      debugPrint('[Tracking] Cache write error: $e');
    }
  }

  static Future<ShipmentTrackingResult> trackWaybill({
    required String waybillNo,
    String courier = 'J&T Cargo',
    CourierConfigModel? configOverride,
    String? phoneSuffix,
    String? captchaId,
    String? captchaAnswer,
    bool forceRefresh = false,
  }) async {
    final cleanWaybill = waybillNo.trim();
    if (cleanWaybill.isEmpty) {
      return ShipmentTrackingResult.failure(waybillNo, 'Nomor resi kosong', courier: courier);
    }

    final configs = await CourierConfigService.getConfigs();
    final config = configOverride ??
        CourierConfigService.resolveCourier(
          waybillNo: cleanWaybill,
          configs: configs,
          preferredName: courier,
        );

    final cacheKey = '${config.id}-$cleanWaybill';
    if (!forceRefresh && _cache.containsKey(cacheKey)) {
      final cached = _cache[cacheKey]!;
      if (DateTime.now().difference(cached.fetchedAt).inMinutes < 60) {
        return cached;
      }
    }

    if (config.requiresCaptcha &&
        ((captchaId == null || captchaId.trim().isEmpty) ||
            (captchaAnswer == null || captchaAnswer.trim().isEmpty))) {
      return ShipmentTrackingResult.failure(
        cleanWaybill,
        'Silakan ketik kode captcha untuk melacak resi ${config.name}',
        courier: config.name,
      );
    }

    if (config.requiresPhoneSuffix && (phoneSuffix == null || phoneSuffix.trim().length < 4)) {
      return ShipmentTrackingResult.failure(
        cleanWaybill,
        'Masukkan 4 digit terakhir no. HP penerima',
        courier: config.name,
      );
    }

    try {
      final result = await _executeRequest(
        config: config,
        waybillNo: cleanWaybill,
        phoneSuffix: phoneSuffix?.trim() ?? '',
        captchaId: captchaId?.trim() ?? '',
        captchaAnswer: captchaAnswer?.trim() ?? '',
      );
      if (result.isSuccess) {
        await _saveToCache(cacheKey, result);
      }
      return result;
    } catch (e) {
      debugPrint('[Tracking] Error (${config.name}): $e');
      return ShipmentTrackingResult.failure(
        cleanWaybill,
        'Gagal terhubung ke ${config.name}: $e',
        courier: config.name,
      );
    }
  }

  static Future<ShipmentTrackingResult> _executeRequest({
    required CourierConfigModel config,
    required String waybillNo,
    required String phoneSuffix,
    required String captchaId,
    required String captchaAnswer,
  }) async {
    final resolvedUrl = _substitute(
      config.urlTemplate,
      waybillNo: waybillNo,
      phoneSuffix: phoneSuffix,
      captchaId: captchaId,
      captchaAnswer: captchaAnswer,
      urlEncode: true,
    );

    final uri = Uri.parse(resolvedUrl);
    final HttpClientRequest request = config.method == 'POST'
        ? await _client.postUrl(uri)
        : await _client.getUrl(uri);

    config.headers.forEach((key, value) {
      request.headers.set(key, value);
    });

    String? sentBody;
    if (config.method == 'POST' && config.bodyTemplate != null && config.bodyTemplate!.isNotEmpty) {
      final isForm = config.contentType == 'form';
      sentBody = _substitute(
        config.bodyTemplate!,
        waybillNo: waybillNo,
        phoneSuffix: phoneSuffix,
        captchaId: captchaId,
        captchaAnswer: captchaAnswer,
        urlEncode: isForm,
      );
      request.write(sentBody);
    }

    debugPrint('[Tracking][REQ] ${config.name} ${config.method} $resolvedUrl');
    debugPrint('[Tracking][HDR] ${config.headers}');
    if (sentBody != null) {
      debugPrint('[Tracking][BODY] $sentBody');
    }

    final response = await request.close();
    final rawBody = await response.transform(utf8.decoder).join();

    debugPrint('[Tracking][RES] ${config.name} HTTP ${response.statusCode}');
    debugPrint('[Tracking][RES_BODY] $rawBody');

    if (response.statusCode != 200) {
      final detail = _extractErrorSnippet(rawBody);
      return ShipmentTrackingResult.failure(
        waybillNo,
        detail.isNotEmpty
            ? 'Server ${config.name} merespon kode ${response.statusCode}: $detail'
            : 'Server ${config.name} merespon kode ${response.statusCode}',
        courier: config.name,
      );
    }

    final decoded = jsonDecode(rawBody);
    return DynamicCourierParser.parse(
      config: config,
      waybillNo: waybillNo,
      decoded: decoded,
    );
  }

  static String _extractErrorSnippet(String rawBody) {
    final trimmed = rawBody.trim();
    if (trimmed.isEmpty) return '';
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is Map<String, dynamic>) {
        final msg = decoded['message'] ?? decoded['error'] ?? decoded['msg'] ?? decoded['desc'];
        if (msg != null && msg.toString().trim().isNotEmpty) {
          return msg.toString().trim();
        }
      } else if (decoded is List && decoded.isNotEmpty) {
        return decoded.first.toString().trim();
      }
    } catch (_) {}
    return trimmed.length > 180 ? '${trimmed.substring(0, 180)}...' : trimmed;
  }

  static String _substitute(
    String template, {
    required String waybillNo,
    required String phoneSuffix,
    required String captchaId,
    required String captchaAnswer,
    required bool urlEncode,
  }) {
    String encode(String val) => urlEncode ? Uri.encodeComponent(val) : val;
    return template
        .replaceAll('{waybill}', encode(waybillNo))
        .replaceAll('{phone}', encode(phoneSuffix))
        .replaceAll('{captchaId}', encode(captchaId))
        .replaceAll('{captchaAnswer}', encode(captchaAnswer));
  }
}
