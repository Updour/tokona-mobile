import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:tokona/features/ai_copilot/data/services/ai_copilot_report_service.dart';
import 'package:tokona/features/customer/domain/models/customer_model.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/product/domain/models/product_unit_model.dart';
import 'package:tokona/features/settings/domain/models/ai_api_key_storage.dart';

class CopilotSaleDraft {
  final ProductModel product;
  final ProductUnitModel? unit;
  final CustomerModel? customer;
  final double qty;
  final double unitPrice;
  final String paymentMethod;

  const CopilotSaleDraft({
    required this.product,
    this.unit,
    this.customer,
    required this.qty,
    required this.unitPrice,
    required this.paymentMethod,
  });

  String get unitName => unit?.unitName ?? product.baseUnit;
  double get conversionFactor => unit?.conversionFactor ?? 1.0;
  double get totalBaseQty => qty * conversionFactor;
  double get total => qty * unitPrice;
}

class CopilotExpenseDraft {
  final String title;
  final double amount;

  const CopilotExpenseDraft({required this.title, required this.amount});
}

class CopilotParseResult {
  final String kind; // 'sale' | 'expense' | 'report_today' | 'report_stock' | 'report_kasbon' | 'text'
  final CopilotSaleDraft? saleDraft;
  final CopilotExpenseDraft? expenseDraft;
  final String message;

  const CopilotParseResult({
    required this.kind,
    this.saleDraft,
    this.expenseDraft,
    required this.message,
  });
}

class AiCopilotParser {
  AiCopilotParser._();

  static const _models = ['gemini-3.5-flash-lite', 'gemini-3.6-flash', 'gemini-3.7-flash', 'gemini-3.8-flash'];

  static double? parseMoneyToken(String raw) {
    final s = raw.toLowerCase().replaceAll('rp', '').replaceAll(' ', '').replaceAll(',', '.').trim();
    if (s.isEmpty) return null;
    if (s.endsWith('jt')) {
      final n = double.tryParse(s.substring(0, s.length - 2));
      return n != null ? n * 1000000 : null;
    }
    if (s.endsWith('rb') || s.endsWith('k')) {
      final cut = s.endsWith('rb') ? 2 : 1;
      final n = double.tryParse(s.substring(0, s.length - cut));
      return n != null ? n * 1000 : null;
    }
    final clean = s.replaceAll('.', '');
    return double.tryParse(clean);
  }

  static CopilotParseResult? parseOffline({
    required String input,
    required List<ProductModel> products,
    required List<CustomerModel> customers,
    ProductModel? pickedProduct,
    CustomerModel? pickedCustomer,
  }) {
    final text = input.trim();
    final lower = text.toLowerCase();

    if (AiCopilotReportService.isReportQuery(lower)) {
      return const CopilotParseResult(kind: 'report_query', message: 'Ringkasan laporan:');
    }
    if (lower.contains('stok kritis') || lower.contains('stok habis') || lower.contains('restok')) {
      return const CopilotParseResult(kind: 'report_stock', message: 'Produk perlu restok:');
    }
    if (lower.contains('kasbon') && (lower.contains('telat') || lower.contains('belum') || lower.contains('cek') || lower.contains('siapa'))) {
      return const CopilotParseResult(kind: 'report_kasbon', message: 'Status kasbon pelanggan:');
    }

    if (lower.startsWith('catat biaya') || lower.startsWith('biaya ') || lower.startsWith('keluar ')) {
      final numMatch = RegExp(r'(?:rp\s*)?(\d+(?:[.,]\d+)?\s*(?:rb|k|jt)?)', caseSensitive: false).firstMatch(text);
      if (numMatch != null) {
        final amount = parseMoneyToken(numMatch.group(1) ?? '');
        if (amount != null && amount > 0) {
          final title = text
              .replaceFirst(RegExp(r'^(catat biaya|biaya|keluar)\s*', caseSensitive: false), '')
              .replaceFirst(numMatch.group(0) ?? '', '')
              .trim();
          return CopilotParseResult(
            kind: 'expense',
            expenseDraft: CopilotExpenseDraft(title: title.isNotEmpty ? title : 'Biaya Operasional', amount: amount),
            message: 'Siap mencatat biaya. Konfirmasi dulu:',
          );
        }
      }
    }

    if (lower.startsWith('jual') || pickedProduct != null) {
      ProductModel? prod = pickedProduct;
      if (prod == null) {
        final atMatch = RegExp(r'@([^\s#,]+)').firstMatch(text);
        final query = atMatch?.group(1)?.toLowerCase() ?? '';
        for (final p in products) {
          if (query.isNotEmpty && p.name.toLowerCase().contains(query)) {
            prod = p;
            break;
          }
          if (query.isEmpty && lower.contains(p.name.toLowerCase())) {
            prod = p;
            break;
          }
        }
      }
      if (prod == null) {
        return const CopilotParseResult(
          kind: 'text',
          message: 'Produk belum dipilih. Ketik @ untuk memilih barang asli dari katalog.',
        );
      }

      CustomerModel? cust = pickedCustomer;
      if (cust == null) {
        final hashMatch = RegExp(r'#([^\s@,]+)').firstMatch(text);
        final cq = hashMatch?.group(1)?.toLowerCase() ?? '';
        if (cq.isNotEmpty) {
          for (final c in customers) {
            if (c.name.toLowerCase().contains(cq)) {
              cust = c;
              break;
            }
          }
        }
      }

      final stripped = text
          .replaceAll(RegExp(r'@[^\s]+'), '')
          .replaceAll(RegExp(r'#[^\s]+'), '')
          .replaceAll(prod.name, '');

      ProductUnitModel? matchedUnit;
      for (final u in prod.units) {
        final uName = u.unitName.toLowerCase();
        if (uName.isNotEmpty && RegExp(r'\b' + RegExp.escape(uName) + r'\b', caseSensitive: false).hasMatch(lower)) {
          matchedUnit = u;
          break;
        }
      }

      double qty = 1;
      final qtyMatch = RegExp(r'jual\s+(\d+(?:[.,]\d+)?)', caseSensitive: false).firstMatch(text);
      if (qtyMatch != null) {
        qty = double.tryParse((qtyMatch.group(1) ?? '1').replaceAll(',', '.')) ?? 1;
      }

      double price = matchedUnit != null && matchedUnit.sellingPrice > 0
          ? matchedUnit.sellingPrice
          : prod.baseSellingPrice;
      final priceMatch = RegExp(r'(?:harga|rp)\s*(\d+(?:[.,]\d+)?\s*(?:rb|k|jt)?)', caseSensitive: false).firstMatch(stripped);
      if (priceMatch != null) {
        final parsed = parseMoneyToken(priceMatch.group(1) ?? '');
        if (parsed != null && parsed > 0) price = parsed;
      } else {
        final nums = RegExp(r'\b(\d{3,}(?:[.,]\d+)?|\d+\s*(?:rb|k|jt))\b', caseSensitive: false).allMatches(stripped);
        for (final m in nums) {
          final parsed = parseMoneyToken(m.group(1) ?? '');
          if (parsed != null && parsed >= 50) {
            price = parsed;
            break;
          }
        }
      }

      String method = 'Kas Tunai';
      if (lower.contains('kasbon') || lower.contains('utang') || lower.contains('tempo')) {
        method = 'KASBON';
      } else if (lower.contains('transfer') || lower.contains('qris') || lower.contains('bca') || lower.contains('bri') || lower.contains('seabank')) {
        method = 'Transfer Bank';
      }

      if (qty <= 0) qty = 1;
      return CopilotParseResult(
        kind: 'sale',
        saleDraft: CopilotSaleDraft(product: prod, unit: matchedUnit, customer: cust, qty: qty, unitPrice: price, paymentMethod: method),
        message: 'Pratinjau transaksi (harga otomatis dari katalog):',
      );
    }

    return null;
  }

  static Future<CopilotParseResult> askGeminiFallback({
    required String input,
    required String storeName,
    String persona = 'kasir',
  }) async {
    const envKey = String.fromEnvironment('GEMINI_API_KEY');
    final apiKey = envKey.isNotEmpty ? envKey : await AiApiKeyStorage.getActiveApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      final low = input.toLowerCase();
      if (low.contains('api') || low.contains('kunci') || low.contains('key')) {
        return const CopilotParseResult(
          kind: 'text',
          message: 'Bisa! Langsung kirim dengan format:\nsimpan api key <kunci-kamu>\n\nKunci disimpan 100% lokal di HP ini (tidak dikirim ke mana-mana). Setelah itu chat bebas online langsung aktif.\nContoh: simpan api key AIzaSy...',
        );
      }
      if (low.contains('nama toko') || low.contains('profil') || low.contains('profile')) {
        return const CopilotParseResult(
          kind: 'text',
          message: 'Bisa! Ketik:\nganti nama toko jadi Nama Toko Baru\n\nNanti saya tampilkan konfirmasi dulu sebelum menyimpan.',
        );
      }
      if (low.contains('margin') || low.contains('pajak') || low.contains('pph')) {
        return const CopilotParseResult(
          kind: 'text',
          message: 'Bisa! Ketik:\n• set target margin 15%\n• set pajak 0.5%',
        );
      }
      if (persona == 'curhat' || low.contains('halo') || low.contains('hai') || low.contains('capek') || low.contains('sepi')) {
        return const CopilotParseResult(
          kind: 'text',
          message: 'Halo, tetap semangat kelola tokonya ya! Untuk ngobrol bebas & saran mendalam, masukkan API Key dulu dengan ketik:\nsimpan api key <kunci-kamu>',
        );
      }
      return const CopilotParseResult(kind: 'text', message: 'API Key belum terpasang, jadi saya belum bisa menjawab pertanyaan bebas ini secara online.\n\nKetik "simpan api key <kunci-kamu>" untuk mengaktifkan chat pintar, atau gunakan perintah cepat: jual / catat biaya / laporan hari ini / stok kritis.');
    }
    final tokonaContext = 'Kamu adalah Asisten resmi di dalam aplikasi kasir TOKONA POS untuk toko "$storeName". '
        'Selalu arahkan jawaban dan solusi ke fitur di dalam aplikasi Tokona POS (Kasir POS, @produk/#pelanggan, Printer Bluetooth, Restok OCR, Laporan Keuangan, Analisa Bisnis, Kasbon WA). '
        'DILARANG menyebut atau merekomendasikan aplikasi kasir kompetitor lain (seperti Moka, Olsera, Majoo, Kasir Pintar, Pawoon). '
        'Jawab ringkas, jelas, dan tuntas dalam bahasa Indonesia tanpa emoji.';
    final roleHint = persona == 'laporan'
        ? '$tokonaContext Fokus pada analisa angka, laba, stok, dan saran praktis.'
        : (persona == 'general'
            ? '$tokonaContext Bantu pertanyaan bisnis, fitur Tokona, pengaturan, kasir, dan laporan.'
            : '$tokonaContext Fokus pada transaksi kasir & biaya. Format cepat: "jual 1 dus @produk #pelanggan tunai" atau "catat biaya listrik 150rb".');
    final prompt = '$roleHint\nPesan user: $input';
    final payload = {
      'contents': [
        {
          'parts': [
            {'text': prompt}
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.3,
        'maxOutputTokens': 1024,
      },
    };
    final masked = apiKey.length > 8 ? '${apiKey.substring(0, 4)}...${apiKey.substring(apiKey.length - 4)} (len=${apiKey.length})' : '(len=${apiKey.length})';
    String? lastError;
    for (final m in _models) {
      try {
        final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$m:generateContent');
        debugPrint('[AsistenAI] POST model=$m key=$masked');
        final res = await http
            .post(uri, headers: {'Content-Type': 'application/json', 'X-goog-api-key': apiKey}, body: jsonEncode(payload))
            .timeout(const Duration(seconds: 8));
        debugPrint('[AsistenAI] status=${res.statusCode} body=${res.body}');
        if (res.statusCode == 200) {
          final body = jsonDecode(res.body) as Map<String, dynamic>;
          final txt = body['candidates']?[0]?['content']?['parts']?[0]?['text']?.toString().trim();
          if (txt != null && txt.isNotEmpty) return CopilotParseResult(kind: 'text', message: txt);
        } else {
          try {
            final err = jsonDecode(res.body) as Map<String, dynamic>;
            final msg = err['error']?['message']?.toString() ?? res.reasonPhrase ?? 'Error';
            lastError = 'Gagal terhubung (HTTP ${res.statusCode}): $msg';
          } catch (_) {
            lastError = 'Gagal terhubung (HTTP ${res.statusCode}).';
          }
          if (res.statusCode == 400 || res.statusCode == 401 || res.statusCode == 403) break;
        }
      } catch (e) {
        debugPrint('[AsistenAI] error model=$m -> $e');
        lastError = 'Koneksi lambat/timeout pada $m. Mencoba model lain...';
      }
    }
    return CopilotParseResult(
      kind: 'text',
      message: lastError ?? 'Tidak ada balasan dari server AI. Coba periksa koneksi internet.',
    );
  }
}
