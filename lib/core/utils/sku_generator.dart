import 'dart:math';

class SkuGenerator {
  SkuGenerator._();

  static String _extractPrefix(String cleanName) {
    if (cleanName.isEmpty) return 'PRD';
    final words = cleanName.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.length >= 3) {
      return words.take(3).map((w) => w[0]).join();
    }
    if (words.length == 2) {
      final first = words[0][0];
      final second = words[1].length >= 2 ? words[1].substring(0, 2) : words[1];
      return '$first$second';
    }
    final single = words.first;
    return single.length >= 3 ? single.substring(0, 3) : single.padRight(3, 'X');
  }

  /// Generates a short, readable SKU like `KKA-482` for "Kopi Kapal Api".
  static String generate(String productName, {DateTime? date, Random? random}) {
    final rng = random ?? Random();
    final cleanName = productName
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9\s]'), '')
        .trim();

    final prefix = _extractPrefix(cleanName);
    final digits = (100 + rng.nextInt(900)).toString();
    return '$prefix-$digits';
  }

  static bool isGeneratedSku(String sku) {
    final trimmed = sku.trim();
    if (trimmed.isEmpty) return false;
    final isShort = RegExp(r'^[A-Za-z0-9]{2,4}-\d{3}$').hasMatch(trimmed);
    final isLegacy = RegExp(r'^[A-Za-z0-9]{3,6}-\d{4,6}-(\d{4}|\d{3}[A-Za-z])$').hasMatch(trimmed);
    return isShort || isLegacy;
  }
}
