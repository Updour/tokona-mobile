import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/settings/domain/models/ai_api_key_storage.dart';

class MarketplaceReceiptOcrResult {
  final double? productSubtotal;
  final double? shippingFee;
  final double? shippingDiscount;
  final double? voucherDiscount;
  final double? serviceFee;
  final double? totalOrder;
  final String? orderNumber;
  final String? storeName;
  final String? paymentMethod;
  final String? imagePath;
  final String? itemName;
  final double? itemQty;
  final String? itemUnit;
  final String? trackingNumber;
  final DateTime? estimatedArrival;

  const MarketplaceReceiptOcrResult({
    this.productSubtotal, this.shippingFee, this.shippingDiscount, this.voucherDiscount,
    this.serviceFee, this.totalOrder, this.orderNumber, this.storeName, this.paymentMethod,
    this.imagePath, this.itemName, this.itemQty, this.itemUnit,
    this.trackingNumber, this.estimatedArrival,
  });

  MarketplaceReceiptOcrResult withImagePath(String path) => MarketplaceReceiptOcrResult(
        productSubtotal: productSubtotal, shippingFee: shippingFee, shippingDiscount: shippingDiscount,
        voucherDiscount: voucherDiscount, serviceFee: serviceFee, totalOrder: totalOrder,
        orderNumber: orderNumber, storeName: storeName, paymentMethod: paymentMethod,
        imagePath: path, itemName: itemName, itemQty: itemQty, itemUnit: itemUnit,
        trackingNumber: trackingNumber, estimatedArrival: estimatedArrival,
      );

  bool get hasAnyValue =>
      (shippingFee ?? 0) > 0 ||
      (shippingDiscount ?? 0) > 0 ||
      (voucherDiscount ?? 0) > 0 ||
      (serviceFee ?? 0) > 0;
}

class MarketplaceReceiptOcrService {
  static Future<String?> getApiKey() async {
    const envKey = String.fromEnvironment('GEMINI_API_KEY');
    if (envKey.isNotEmpty) return envKey;
    return AiApiKeyStorage.getActiveApiKey();
  }

  static Future<void> saveApiKey(String key) async {
    final list = await AiApiKeyStorage.loadHistory();
    final entry = AiApiKeyEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      label: 'Gemini Key #${list.length + 1}',
      apiKey: key.trim(),
      createdAt: DateTime.now(),
    );
    await AiApiKeyStorage.saveHistory([entry, ...list], activeId: entry.id);
  }

  static Future<MarketplaceReceiptOcrResult?> pickAndScan(BuildContext context, {ImageSource? preferredSource}) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final apiKey = await getApiKey();
    if (!context.mounted) return null;
    if (apiKey == null || apiKey.isEmpty) {
      AppToast.showWarning(context, 'Atur Gemini API Key terlebih dahulu di menu Profil');
      return null;
    }

    final source = preferredSource ?? await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(leading: const Icon(Icons.camera_alt_outlined), title: const Text('Kamera'), onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          ListTile(leading: const Icon(Icons.photo_library_outlined), title: const Text('Galeri'), onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
        ]),
      ),
    );
    if (source == null) return null;

    final picker = ImagePicker();
    final picked = source == ImageSource.camera
        ? await picker.pickImage(source: source)
        : await picker.pickImage(source: source, maxWidth: 800, imageQuality: 65);
    if (picked == null) return null;
    return scanFilePath(picked.path, apiKey: apiKey);
  }

  static Future<MarketplaceReceiptOcrResult?> scanFilePath(String path, {String? apiKey}) async {
    final key = apiKey ?? await getApiKey();
    final localText = await _extractTextLocally(path);
    if (localText != null && localText.length > 20) {
      final localParsed = _parseLocalText(localText);
      final isComplete = (localParsed.totalOrder ?? 0) > 0 &&
          (localParsed.hasAnyValue || localParsed.trackingNumber != null || localParsed.orderNumber != null);
      if (isComplete) return localParsed.withImagePath(path);
      if (key == null || key.isEmpty) return localParsed.withImagePath(path);
      final res = await _parseTextWithGemini(localText, key, fallback: localParsed);
      return res.withImagePath(path);
    }
    if (key == null || key.isEmpty) return null;
    final res = await _scanImageWithGemini(path, key);
    return res.withImagePath(path);
  }

  static Future<String?> _extractTextLocally(String path) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer
          .processImage(InputImage.fromFilePath(path))
          .timeout(const Duration(seconds: 4));
      final lines = recognized.blocks.expand((b) => b.lines).toList()
        ..sort((a, b) => a.boundingBox.top.compareTo(b.boundingBox.top));
      final rows = <List<TextLine>>[];
      for (final line in lines) {
        if (rows.isEmpty || (line.boundingBox.top - rows.last.first.boundingBox.top).abs() > 30) {
          rows.add([line]);
        } else {
          rows.last.add(line);
        }
      }
      final text = rows.map((row) {
        row.sort((a, b) => a.boundingBox.left.compareTo(b.boundingBox.left));
        return row.map((l) => l.text.trim()).where((t) => t.isNotEmpty).join(' ');
      }).join('\n');
      debugPrint('[GEMINI_OCR] Grouped rows:\n$text');
      return text;
    } catch (e) {
      debugPrint('[GEMINI_OCR] Local extract skipped: $e');
      return null;
    } finally {
      await recognizer.close();
    }
  }

  static Future<MarketplaceReceiptOcrResult> _parseTextWithGemini(
    String ocrText,
    String apiKey, {
    MarketplaceReceiptOcrResult? fallback,
  }) async {
    final prompt = 'Ekstrak teks struk marketplace ke JSON murni tanpa markdown:\n'
        '{"shippingFee":number,"shippingDiscount":number,"voucherDiscount":number,'
        '"serviceFee":number,"totalOrder":number,"trackingNumber":string|null,'
        '"estimatedArrival":string|null,"orderNumber":string|null,"storeName":string|null,'
        '"paymentMethod":string|null,"itemName":string|null,"itemQty":number|null,"itemUnit":string|null}.\n'
        'Nominal positif tanpa Rp/titik; kosong=0.\n\n$ocrText';

    try {
      return await _callGemini(
        apiKey: apiKey,
        parts: [{'text': prompt}],
        timeoutSeconds: 6,
      );
    } catch (e) {
      debugPrint('[GEMINI_OCR] Fallback ke parser lokal karena: $e');
      final localParsed = fallback ?? _parseLocalText(ocrText);
      if (localParsed.hasAnyValue || (localParsed.totalOrder ?? 0) > 0) return localParsed;
      rethrow;
    }
  }

  static MarketplaceReceiptOcrResult _parseLocalText(String rawText) {
    final lines = rawText.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    double? productSubtotal, shippingFee, shippingDiscount, voucherDiscount, serviceFee, totalOrder, itemQty;
    String? orderNumber, storeName, paymentMethod, itemName, itemUnit, trackingNumber;
    DateTime? estimatedArrival;
    for (var i = 0; i < lines.length; i++) {
      final lower = lines[i].toLowerCase();
      final next = (i + 1 < lines.length) ? lines[i + 1] : '';
      final amount = _extractRp(lines[i]) ?? _extractRp(next);
      if (storeName == null && lines[i].endsWith('>') && !lower.contains('hubungi') && !lower.contains('customer') && !lower.contains('bantuan') && !lower.contains('pengembalian')) {
        final candidate = lines[i].substring(0, lines[i].length - 1).trim();
        if (candidate.length >= 3) storeName = candidate;
      }
      if (itemQty == null) {
        final qm = RegExp(r'(\d+)\s*(DUS|KARTON|PAK|BOX|PCS|LSN|LUSIN|SAK|BAL|RTG|RENTENG)\b', caseSensitive: false).firstMatch(lines[i]);
        if (qm != null) {
          itemQty = double.tryParse(qm.group(1)!);
          itemUnit = qm.group(2);
          final prev = (i > 0) ? lines[i - 1] : '';
          itemName = '${prev.isNotEmpty ? "$prev " : ""}${lines[i]}';
        }
      }
      if (lower.contains('subtotal produk') || lower == 'subtotal' || lower.startsWith('subtotal rp')) {
        productSubtotal ??= amount;
      } else if (lower.contains('subtotal pengiriman') || lower.contains('ongkos kirim') || lower == 'pengiriman' || lower.startsWith('pengiriman rp')) {
        shippingFee ??= amount;
      } else if (lower.contains('diskon pengiriman') || lower.contains('gratis ongkir') || lower.contains('voucher ongkir')) {
        shippingDiscount ??= amount;
      } else if (lower.contains('voucher') || lower.contains('kupon')) {
        if (amount != null) voucherDiscount = (voucherDiscount ?? 0) + amount;
      } else if (lower.contains('biaya layanan') || lower.contains('biaya penanganan')) {
        serviceFee ??= amount;
      } else if (lower.contains('total pesanan') || lower.contains('total pembayaran') || lower.startsWith('total:') || lower.startsWith('total rp')) {
        totalOrder ??= amount;
      } else if (lower.contains('pesanan') && !lower.contains('total') && !lower.contains('rincian') && !lower.contains('batalkan')) {
        final m = RegExp(r'\b(?=[A-Z0-9]*\d)[A-Z0-9]{10,20}\b').firstMatch(lines[i].toUpperCase()) ??
            RegExp(r'\b(?=[A-Z0-9]*\d)[A-Z0-9]{10,20}\b').firstMatch(next.toUpperCase());
        orderNumber ??= m?.group(0);
      } else if (lower.contains('metode pembayaran') || lower.startsWith('pembayaran')) {
        final after = lines[i].replaceFirst(RegExp(r'(metode )?pembayaran[:\s]*', caseSensitive: false), '').trim();
        paymentMethod ??= after.isNotEmpty ? after : (next.isNotEmpty ? next : null);
      } else if (lower.contains('info pengiriman')) {
        final m = RegExp(r':\s*([A-Z0-9]{8,22})\b', caseSensitive: false).firstMatch(next);
        trackingNumber ??= m?.group(1);
      } else if (lower.contains('belum tiba') || lower.contains('estimasi tiba')) {
        final dm = RegExp(r'(\d{2})-(\d{2})-(\d{4})').firstMatch(lines[i]);
        if (dm != null) {
          estimatedArrival ??= DateTime.tryParse('${dm.group(3)}-${dm.group(2)}-${dm.group(1)}');
        }
      }
      trackingNumber ??= RegExp(r'\bSPXID[A-Z0-9]{6,18}\b', caseSensitive: false).firstMatch(lines[i])?.group(0);
    }
    if (paymentMethod == null) {
      for (final line in lines) {
        final m = RegExp(r'\b(Bank\s+[A-Za-z]+|SeaBank|SPayLater|Shopee\s*PayLater|ShopeePay|COD|OVO|GoPay|DANA|QRIS)\b', caseSensitive: false).firstMatch(line);
        if (m != null) { paymentMethod = m.group(0); break; }
      }
    }
    return MarketplaceReceiptOcrResult(
      productSubtotal: productSubtotal, shippingFee: shippingFee, shippingDiscount: shippingDiscount,
      voucherDiscount: voucherDiscount, serviceFee: serviceFee, totalOrder: totalOrder,
      orderNumber: orderNumber, storeName: storeName, paymentMethod: paymentMethod,
      itemName: itemName, itemQty: itemQty, itemUnit: itemUnit,
      trackingNumber: trackingNumber, estimatedArrival: estimatedArrival,
    );
  }

  static double? _extractRp(String text) {
    final m = RegExp(r'rp\s*([0-9.,]+)', caseSensitive: false).firstMatch(text);
    if (m == null) return null;
    final digits = m.group(1)!.replaceAll(RegExp(r'[^0-9]'), '');
    return digits.isEmpty ? null : double.tryParse(digits);
  }

  static Future<MarketplaceReceiptOcrResult> _scanImageWithGemini(String path, String apiKey) async {
    final bytes = await File(path).readAsBytes();
    final b64 = base64Encode(bytes);
    final prompt = 'Ekstrak rincian biaya struk marketplace ke JSON murni tanpa markdown: '
        '{"shippingFee":number,"shippingDiscount":number,"voucherDiscount":number,'
        '"serviceFee":number,"totalOrder":number,"trackingNumber":string|null,'
        '"estimatedArrival":string|null,"orderNumber":string|null}. Nominal positif tanpa Rp/titik; kosong=0.';

    return _callGemini(
      apiKey: apiKey,
      parts: [{'text': prompt}, {'inline_data': {'mime_type': 'image/jpeg', 'data': b64}}],
      timeoutSeconds: 15,
    );
  }

  static Future<MarketplaceReceiptOcrResult> _callGemini({
    required String apiKey,
    required List<Map<String, dynamic>> parts,
    required int timeoutSeconds,
  }) async {
    const models = ['gemini-3.8-flash', 'gemini-3.7-flash', 'gemini-3.6-flash'];
    late http.Response res;
    for (final model in models) {
      final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent');
      res = await http
          .post(uri, headers: {'Content-Type': 'application/json', 'X-goog-api-key': apiKey}, body: jsonEncode({'contents': [{'parts': parts}], 'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.1}}))
          .timeout(Duration(seconds: timeoutSeconds));
      if (res.statusCode == 200 || res.statusCode == 401 || res.statusCode == 403) break;
    }

    debugPrint('[GEMINI_OCR] Status: ${res.statusCode} | Body: ${res.body}');

    if (res.statusCode != 200) {
      String msg = 'HTTP ${res.statusCode}';
      try {
        final err = jsonDecode(res.body) as Map<String, dynamic>;
        msg = (err['error']?['message'] as String?) ?? msg;
      } catch (_) {}
      throw Exception(msg);
    }

    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final text = body['candidates']?[0]?['content']?['parts']?[0]?['text'] as String? ?? '{}';
    final data = jsonDecode(text) as Map<String, dynamic>;
    return MarketplaceReceiptOcrResult(
      productSubtotal: (data['productSubtotal'] as num?)?.toDouble(), shippingFee: (data['shippingFee'] as num?)?.toDouble(),
      shippingDiscount: (data['shippingDiscount'] as num?)?.toDouble(), voucherDiscount: (data['voucherDiscount'] as num?)?.toDouble(),
      serviceFee: (data['serviceFee'] as num?)?.toDouble(), totalOrder: (data['totalOrder'] as num?)?.toDouble(),
      orderNumber: data['orderNumber'] as String?, storeName: data['storeName'] as String?, paymentMethod: data['paymentMethod'] as String?,
      itemName: data['itemName'] as String?, itemQty: (data['itemQty'] as num?)?.toDouble(), itemUnit: data['itemUnit'] as String?,
      trackingNumber: data['trackingNumber'] as String?,
      estimatedArrival: data['estimatedArrival'] is String ? DateTime.tryParse(data['estimatedArrival'] as String) : null,
    );
  }
}
