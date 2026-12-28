import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';

class CaptchaChallenge {
  final String captchaId;
  final Uint8List imageBytes;

  const CaptchaChallenge({
    required this.captchaId,
    required this.imageBytes,
  });
}

class CaptchaService {
  CaptchaService._();

  static final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 12);

  static const String _chars = 'abcdefghijklmnopqrstuvwxyz0123456789';

  static String generateCaptchaId({int length = 26}) {
    final rand = Random.secure();
    return List.generate(length, (_) => _chars[rand.nextInt(_chars.length)]).join();
  }

  static Future<CaptchaChallenge?> fetchCaptchaImage({
    required String reloadUrlTemplate,
    String? existingId,
  }) async {
    final usesPlaceholder = reloadUrlTemplate.contains('{captchaId}');
    final fallbackId = (existingId != null && existingId.trim().isNotEmpty)
        ? existingId.trim()
        : generateCaptchaId();

    final url = usesPlaceholder
        ? reloadUrlTemplate.replaceAll('{captchaId}', Uri.encodeComponent(fallbackId))
        : reloadUrlTemplate;

    try {
      final request = await _client.getUrl(Uri.parse(url));
      request.headers.set('Accept', 'application/json, image/*, */*');
      request.headers.set('User-Agent', 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36');
      request.headers.set('Referer', 'https://anteraja.id/id/tracking');

      final response = await request.close();
      if (response.statusCode != 200) {
        debugPrint('[CaptchaService] HTTP ${response.statusCode} for $url');
        return null;
      }

      final contentType = (response.headers.contentType?.mimeType ?? '').toLowerCase();
      final bytes = await consolidateHttpClientResponseBytes(response);
      if (bytes.isEmpty) return null;

      if (contentType.contains('json')) {
        final decoded = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
        final serverId = decoded['captchaId']?.toString() ?? fallbackId;
        final rawB64 = (decoded['captchaImg']?.toString() ?? '')
            .replaceFirst(RegExp(r'^data:image/[^;]+;base64,'), '')
            .trim();
        if (rawB64.isEmpty) return null;
        return CaptchaChallenge(captchaId: serverId, imageBytes: base64Decode(rawB64));
      }

      return CaptchaChallenge(captchaId: fallbackId, imageBytes: bytes);
    } catch (e) {
      debugPrint('[CaptchaService] Failed fetching captcha image: $e');
      return null;
    }
  }
}
