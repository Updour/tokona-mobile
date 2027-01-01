import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:tokona/features/payment/presentation/controllers/paylater_settlement_controller.dart';

class PaylaterSettlementReader {
  PaylaterSettlementReader._();

  static Future<Map<String, SettlementRecord>> loadRecords() async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final f = File(p.join(docsDir.path, 'tokona_paylater_settlement.json'));
      if (!f.existsSync()) return const {};
      final decoded = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      final raw = decoded['records'] as Map<String, dynamic>? ?? const {};
      final out = <String, SettlementRecord>{};
      raw.forEach((k, v) {
        if (v is Map<String, dynamic>) out[k] = SettlementRecord.fromMap(v);
      });
      return out;
    } catch (_) {
      return const {};
    }
  }
}
