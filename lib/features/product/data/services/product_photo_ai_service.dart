import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/settings/domain/models/ai_api_key_storage.dart';

class ProductPhotoAiResult {
  final String? name;
  final String? baseUnit;
  final String? category;

  const ProductPhotoAiResult({this.name, this.baseUnit, this.category});
}

class ProductProfitAiResult {
  final String status;
  final String verdict;
  final double? recommendedPrice;
  final String tips;

  const ProductProfitAiResult({
    required this.status,
    required this.verdict,
    this.recommendedPrice,
    required this.tips,
  });
}

class ProductPhotoAiService {
  static const _models = ['gemini-3.8-flash', 'gemini-3.7-flash', 'gemini-3.6-flash'];
  static final _uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/${_models.first}:generateContent');

  static Future<http.Response> _postWithFallback(String apiKey, Map<String, dynamic> payload) async {
    http.Response? lastRes;
    for (final model in _models) {
      final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent');
      lastRes = await http
          .post(uri, headers: {'Content-Type': 'application/json', 'X-goog-api-key': apiKey}, body: jsonEncode(payload))
          .timeout(const Duration(seconds: 15));
      if (lastRes.statusCode == 200) return lastRes;
      if (lastRes.statusCode == 401 || lastRes.statusCode == 403) return lastRes;
    }
    return lastRes!;
  }

  static Future<String?> _getApiKey() async {
    const envKey = String.fromEnvironment('GEMINI_API_KEY');
    if (envKey.isNotEmpty) return envKey;
    return AiApiKeyStorage.getActiveApiKey();
  }

  static Future<ProductPhotoAiResult?> analyzeProductImage(String imagePath, {List<String>? categories}) async {
    final apiKey = await _getApiKey();
    if (apiKey == null || apiKey.isEmpty) return null;

    final bytes = await File(imagePath).readAsBytes();
    final catHint = (categories != null && categories.isNotEmpty) ? categories.join('|') : 'Makanan|Minuman|Sembako|Rokok|Kebersihan|Lainnya';
    final prompt = 'Baca kemasan produk pada foto ini dan kembalikan JSON murni tanpa markdown: '
        '{"name": "Nama Produk Lengkap & Rapi (misal: Indomie Goreng Original 85g)", '
        '"baseUnit": "pcs|botol|sachet|dus|pak|kaleng|kg", '
        '"category": "pilih satu yang paling cocok: $catHint"}. '
        'Jika tidak terbaca, isi null.';

    final res = await http.post(
      _uri,
      headers: {'Content-Type': 'application/json', 'X-goog-api-key': apiKey},
      body: jsonEncode({
        'contents': [
          {
            'parts': [
              {'text': prompt},
              {'inline_data': {'mime_type': 'image/jpeg', 'data': base64Encode(bytes)}},
            ]
          }
        ],
        'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.1},
      }),
    );

    if (res.statusCode != 200) return null;
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final text = body['candidates']?[0]?['content']?['parts']?[0]?['text'] as String? ?? '{}';
    final data = jsonDecode(text) as Map<String, dynamic>;

    return ProductPhotoAiResult(
      name: (data['name'] as String?)?.trim(),
      baseUnit: (data['baseUnit'] as String?)?.trim(),
      category: (data['category'] as String?)?.trim(),
    );
  }

  static Future<ProductProfitAiResult?> analyzeProductProfitability(ProductModel product) async {
    final apiKey = await _getApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      throw Exception('Gemini API Key belum diatur di menu Profil.');
    }

    final estProfit = product.stockBase * product.marginPerBaseUnit;
    final unitsInfo = product.units.map((u) => '1 ${u.unitName}=${u.conversionFactor.toInt()} ${product.baseUnit} (HPP ${u.costPrice.toInt()}, Jual ${u.sellingPrice.toInt()})').join('; ');
    final prompt = 'Kamu asisten bisnis toko ritel Indonesia. Evaluasi kelayakan harga & estimasi keuntungan produk ini dan kembalikan JSON murni tanpa markdown:\n'
        'Produk: ${product.name} | Kategori: ${product.category ?? "Umum"} | Satuan: ${product.baseUnit}\n'
        'Stok: ${product.stockBase} | HPP: Rp${product.baseCostPrice.toInt()} | Harga Jual: Rp${product.baseSellingPrice.toInt()} | '
        'Margin HPP: ${product.marginPercentage.toStringAsFixed(1)}% | Est. Untung Total Stok: Rp${estProfit.toInt()}\n'
        '${unitsInfo.isNotEmpty ? "Kemasan Bertingkat: $unitsInfo\n" : ""}'
        'Format JSON: {"status": "sehat|tipis|rugi|tinggi", "verdict": "1 kalimat singkat apakah harga & untung sudah sesuai", '
        '"recommendedPrice": angka_bulat_saran_harga_jual_atau_null, "tips": "1 kalimat saran praktis singkat"}.';

    final res = await _postWithFallback(apiKey, {
      'contents': [{'parts': [{'text': prompt}]}],
      'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.2},
    });

    if (res.statusCode != 200) {
      String msg = 'Gagal menghubungi Gemini (HTTP ${res.statusCode})';
      try {
        final err = jsonDecode(res.body) as Map<String, dynamic>;
        msg = (err['error']?['message'] as String?) ?? msg;
      } catch (_) {}
      throw Exception(msg);
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final text = body['candidates']?[0]?['content']?['parts']?[0]?['text'] as String? ?? '{}';
    final data = jsonDecode(text) as Map<String, dynamic>;

    return ProductProfitAiResult(
      status: (data['status'] as String?)?.toLowerCase().trim() ?? 'sehat',
      verdict: (data['verdict'] as String?)?.trim() ?? 'Margin produk terhitung normal.',
      recommendedPrice: (data['recommendedPrice'] as num?)?.toDouble(),
      tips: (data['tips'] as String?)?.trim() ?? '',
    );
  }

  static Future<double?> suggestSellingPrice({
    required String name,
    String? category,
    String? baseUnit,
    required double costPrice,
  }) async {
    if (costPrice <= 0) return null;
    final apiKey = await _getApiKey();
    if (apiKey == null || apiKey.isEmpty) throw Exception('Atur Gemini API Key di Profil untuk saran AI');

    final prompt = 'Berikan 1 angka bulat harga jual ritel yang wajar & menguntungkan (dibulatkan ratusan/ribuan Rupiah terdekat) untuk toko ritel Indonesia.\n'
        'Produk: ${name.isEmpty ? "Barang Dagangan" : name} | Kategori: ${category ?? "Umum"} | Satuan: ${baseUnit ?? "pcs"} | HPP Modal: Rp${costPrice.toInt()}.\n'
        'Kembalikan JSON murni tanpa markdown: {"sellingPrice": angka_bulat}.';

    final res = await _postWithFallback(apiKey, {
      'contents': [{'parts': [{'text': prompt}]}],
      'generationConfig': {'responseMimeType': 'application/json', 'temperature': 0.1},
    });

    if (res.statusCode != 200) {
      String msg = 'Gagal memuat saran AI (HTTP ${res.statusCode})';
      try { msg = (jsonDecode(res.body)['error']?['message'] as String?) ?? msg; } catch (_) {}
      throw Exception(msg);
    }
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    final text = body['candidates']?[0]?['content']?['parts']?[0]?['text'] as String? ?? '{}';
    final data = jsonDecode(text) as Map<String, dynamic>;
    return (data['sellingPrice'] as num?)?.toDouble();
  }
}
