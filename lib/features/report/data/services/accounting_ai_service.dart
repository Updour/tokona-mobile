import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/report/data/daos/financial_statement_dao.dart';
import 'package:tokona/features/report/domain/models/accounting_journal_models.dart';
import 'package:tokona/features/settings/domain/models/ai_api_key_storage.dart';

class AccountingAnomaly {
  final String title;
  final String detail;
  final bool isCritical;

  const AccountingAnomaly({
    required this.title,
    required this.detail,
    this.isCritical = false,
  });
}

class AccountingAiService {
  AccountingAiService._();

  static const _models = ['gemini-3.5-flash-lite', 'gemini-3.6-flash', 'gemini-3.7-flash', 'gemini-3.8-flash'];

  static List<AccountingAnomaly> detectAnomalies({
    required ProfitLossData pl,
    required BalanceSheetData bs,
    required List<TrialBalanceRow> trialBalance,
  }) {
    final list = <AccountingAnomaly>[];
    final debit = trialBalance.fold<double>(0, (s, r) => s + r.debitTotal);
    final credit = trialBalance.fold<double>(0, (s, r) => s + r.creditTotal);

    if ((debit - credit).abs() >= 0.5) {
      list.add(AccountingAnomaly(
        title: 'Neraca Saldo Tidak Seimbang',
        detail: 'Selisih Debit dan Kredit sebesar ${CurrencyFormatter.format((debit - credit).abs())}. Cek jurnal manual/impor.',
        isCritical: true,
      ));
    }
    if (pl.netProfit < 0) {
      list.add(AccountingAnomaly(
        title: 'Periode Ini Mengalami Rugi Bersih',
        detail: 'Laba bersih negatif ${CurrencyFormatter.format(pl.netProfit)}. Tinjau beban operasional atau harga jual.',
        isCritical: true,
      ));
    }
    if (bs.priveWithdrawn > 0 && bs.priveWithdrawn > pl.netProfit && pl.netProfit >= 0) {
      list.add(AccountingAnomaly(
        title: 'Prive Melebihi Laba Bersih',
        detail: 'Tarik modal (${CurrencyFormatter.format(bs.priveWithdrawn)}) lebih tinggi dari laba (${CurrencyFormatter.format(pl.netProfit)}).',
      ));
    }
    if (pl.netSales > 0 && pl.operatingExpenses > pl.netSales * 0.30) {
      final pct = (pl.operatingExpenses / pl.netSales * 100).toStringAsFixed(0);
      list.add(AccountingAnomaly(
        title: 'Beban Operasional Tinggi ($pct%)',
        detail: 'Biaya toko melebihi 30% omset bersih. Evaluasi pos pengeluaran terbesar.',
      ));
    }
    if (pl.grossSales > 0 && pl.discountTotal > pl.grossSales * 0.10) {
      final pct = (pl.discountTotal / pl.grossSales * 100).toStringAsFixed(0);
      list.add(AccountingAnomaly(
        title: 'Diskon Besar ($pct% dari Penjualan)',
        detail: 'Total diskon ${CurrencyFormatter.format(pl.discountTotal)} berpotensi menekan margin kotor.',
      ));
    }
    if (bs.cashAndBank > 0 && bs.receivables > bs.cashAndBank * 0.5) {
      list.add(AccountingAnomaly(
        title: 'Piutang Kasbon Cukup Tinggi',
        detail: 'Piutang (${CurrencyFormatter.format(bs.receivables)}) melebihi 50% saldo Kas & Bank.',
      ));
    }
    if (bs.pendingRefund > 0) {
      list.add(AccountingAnomaly(
        title: 'Ada Dana Refund Tertahan',
        detail: 'Segera pantau pengembalian dana sebesar ${CurrencyFormatter.format(bs.pendingRefund)}.',
      ));
    }
    return list;
  }

  static Future<String> askAi({
    required String question,
    required String storeName,
    required String periodLabel,
    required ProfitLossData pl,
    required BalanceSheetData bs,
    required double taxRatePct,
    required List<AccountingAnomaly> anomalies,
  }) async {
    const envKey = String.fromEnvironment('GEMINI_API_KEY');
    final apiKey = envKey.isNotEmpty ? envKey : await AiApiKeyStorage.getActiveApiKey();
    if (apiKey == null || apiKey.isEmpty) {
      return 'API Key AI belum diatur. Buka Profile > API Key AI untuk mengaktifkan chat analisa online.';
    }

    final estTax = pl.netSales > 0 ? pl.netSales * taxRatePct / 100 : 0.0;
    final contextSummary = '''
Toko: $storeName ($periodLabel)
Omset Bersih: ${CurrencyFormatter.format(pl.netSales)}
Diskon: ${CurrencyFormatter.format(pl.discountTotal)}
HPP: ${CurrencyFormatter.format(pl.cogs)}
Laba Kotor: ${CurrencyFormatter.format(pl.grossProfit)} (${pl.grossMarginPct.toStringAsFixed(1)}%)
Beban Operasional: ${CurrencyFormatter.format(pl.operatingExpenses)}
Laba Bersih: ${CurrencyFormatter.format(pl.netProfit)} (${pl.netMarginPct.toStringAsFixed(1)}%)
Est. Pajak ($taxRatePct%): ${CurrencyFormatter.format(estTax)}
Kas & Bank: ${CurrencyFormatter.format(bs.cashAndBank)}
Piutang Kasbon: ${CurrencyFormatter.format(bs.receivables)}
Aset Stok: ${CurrencyFormatter.format(bs.inventoryValue)}
Modal Disetor: ${CurrencyFormatter.format(bs.capitalAdded)}
Prive: ${CurrencyFormatter.format(bs.priveWithdrawn)}
Anomali terdeteksi: ${anomalies.isEmpty ? 'Tidak ada' : anomalies.map((a) => a.title).join(', ')}
''';

    final prompt = 'Kamu adalah konsultan akuntansi UMKM Indonesia yang ramah dan ringkas. '
        'Jawab dalam bahasa Indonesia sederhana, maksimal 4 poin singkat tanpa markdown rumit atau emoji.\n\n'
        'Data keuangan:\n$contextSummary\nPertanyaan pemilik toko: $question';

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

    try {
      for (final model in _models) {
        final uri = Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent');
        final res = await http
            .post(uri, headers: {'Content-Type': 'application/json', 'X-goog-api-key': apiKey}, body: jsonEncode(payload))
            .timeout(const Duration(seconds: 18));
        if (res.statusCode == 200) {
          final body = jsonDecode(res.body) as Map<String, dynamic>;
          final text = body['candidates']?[0]?['content']?['parts']?[0]?['text']?.toString().trim();
          if (text != null && text.isNotEmpty) return text;
        }
        if (res.statusCode == 401 || res.statusCode == 403) {
          return 'API Key AI tidak valid atau dibatasi. Periksa di Profile > API Key AI.';
        }
      }
      return 'Layanan AI sedang sibuk. Coba ulangi beberapa saat lagi.';
    } catch (_) {
      return 'Tidak dapat terhubung ke AI (cek koneksi internet). Deteksi anomali offline di atas tetap aktif.';
    }
  }
}
