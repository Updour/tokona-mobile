import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/database/database_tables.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/product/data/services/product_photo_ai_service.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/settings/presentation/controllers/ai_assistant_settings_controller.dart';

class ProductDetailAiCard extends ConsumerStatefulWidget {
  final ProductModel product;

  const ProductDetailAiCard({super.key, required this.product});

  @override
  ConsumerState<ProductDetailAiCard> createState() => _ProductDetailAiCardState();
}

class _ProductDetailAiCardState extends ConsumerState<ProductDetailAiCard> {
  bool _loading = false;
  ProductProfitAiResult? _result;
  String? _error;
  double _avgDailySold = 0;
  double? _hppChangePct;
  double? _prevHpp;
  double? _latestHpp;
  bool _insightsLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadLocalInsights();
  }

  Future<void> _loadLocalInsights() async {
    final p = widget.product;
    final db = await AppDatabase.instance.database;
    double sold30 = 0;
    double? prevCost;
    double? lastCost;

    try {
      final cutoff = DateTime.now().subtract(const Duration(days: 30)).toIso8601String();
      final res = await db.rawQuery('''
        SELECT COALESCE(SUM(si.${DatabaseTables.columnSaleItemQuantity} * COALESCE(si.${DatabaseTables.columnSaleItemConversionFactor}, 1.0)), 0.0) AS qty
        FROM ${DatabaseTables.saleItems} si
        INNER JOIN ${DatabaseTables.sales} s ON si.${DatabaseTables.columnSaleItemSaleId} = s.${DatabaseTables.columnId}
        WHERE si.${DatabaseTables.columnSaleItemProductId} = ?
          AND UPPER(s.${DatabaseTables.columnSaleStatus}) != 'VOIDED'
          AND s.${DatabaseTables.columnCreatedAt} >= ?
      ''', [p.id, cutoff]);
      sold30 = (res.first['qty'] as num?)?.toDouble() ?? 0;
    } catch (_) {}

    try {
      final batches = await db.rawQuery(
        'SELECT unit_cost FROM stock_batches WHERE product_id = ? AND unit_cost > 0 ORDER BY created_at DESC LIMIT 2',
        [p.id],
      );
      if (batches.length >= 2) {
        lastCost = (batches[0]['unit_cost'] as num?)?.toDouble();
        prevCost = (batches[1]['unit_cost'] as num?)?.toDouble();
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _avgDailySold = sold30 / 30.0;
      _latestHpp = lastCost;
      _prevHpp = prevCost;
      if (lastCost != null && prevCost != null && prevCost > 0) {
        _hppChangePct = ((lastCost - prevCost) / prevCost) * 100;
      }
      _insightsLoaded = true;
    });
  }

  Future<void> _runAnalysis() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ProductPhotoAiService.analyzeProductProfitability(widget.product);
      if (!mounted) return;
      setState(() {
        _loading = false;
        _result = res;
        if (res == null) _error = 'Gagal memuat analisis AI. Pastikan API Key AI aktif.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final amber = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    final red = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);

    final daysLeft = _avgDailySold > 0 ? (p.stockBase / _avgDailySold).floor() : null;
    final restockTarget = _avgDailySold > 0 ? ((_avgDailySold * 14) - p.stockBase).ceil().clamp(0, 99999) : 0;
    final forecastColor = daysLeft == null ? context.textSub : (daysLeft <= 5 ? red : (daysLeft <= 10 ? amber : green));
    final aiCfg = ref.watch(aiAssistantSettingsProvider);
    final suggestedPrice = aiCfg.suggestSellingPrice(p.baseCostPrice);
    final belowTarget = p.baseCostPrice > 0 && p.marginPercentage + 0.1 < aiCfg.targetMarginPct;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('PREDIKSI & AI', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6)),
              const Spacer(),
              InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: _loading ? null : _runAnalysis,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.11),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_loading)
                        SizedBox(width: 11, height: 11, child: CircularProgressIndicator(strokeWidth: 2, color: accent))
                      else
                        Icon(_result == null ? Icons.auto_awesome_rounded : Icons.refresh_rounded, size: 12.5, color: accent),
                      const SizedBox(width: 5),
                      Text(_loading ? 'Cek...' : (_result == null ? 'Analisa AI' : 'Ulangi'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: accent)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_insightsLoaded) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _insightTile(
                    context,
                    'Prediksi Stok',
                    daysLeft == null
                        ? 'Belum laku'
                        : (daysLeft <= 0 ? 'Habis hari ini' : '~$daysLeft hari lagi'),
                    daysLeft == null
                        ? '0 terjual / 30 hr'
                        : '${_avgDailySold.toStringAsFixed(1)} ${p.baseUnit}/hr${restockTarget > 0 ? ' • Restok $restockTarget' : ''}',
                    forecastColor,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _insightTile(
                    context,
                    'Tren HPP',
                    _hppChangePct == null
                        ? 'HPP Stabil'
                        : '${_hppChangePct! > 0 ? '+' : ''}${_hppChangePct!.toStringAsFixed(1)}%',
                    _prevHpp != null && _latestHpp != null
                        ? '${CurrencyFormatter.format(_prevHpp!)} → ${CurrencyFormatter.format(_latestHpp!)}'
                        : '1 batch modal tercatat',
                    _hppChangePct == null
                        ? context.textSub
                        : (_hppChangePct! > 1 ? amber : (_hppChangePct! < -1 ? green : context.textSub)),
                  ),
                ),
              ],
            ),
          ],
          if (p.baseCostPrice > 0) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: (belowTarget ? amber : green).withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Target Margin ${aiCfg.targetMarginPct.toStringAsFixed(0)}%', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: context.textSub)),
                      Text('Saran Jual: ${CurrencyFormatter.format(suggestedPrice)}', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: accent)),
                    ]),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (belowTarget ? amber : green).withValues(alpha: isDark ? 0.20 : 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      belowTarget ? 'Di bawah target' : 'Sesuai target',
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: belowTarget ? amber : green),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_error != null || _result != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: context.surfaceColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
              child: _error != null
                  ? Text(_error!, style: TextStyle(fontSize: 11.5, color: amber))
                  : _buildAiResult(context, _result!, accent),
            ),
          ],
        ],
      ),
    );
  }

  Widget _insightTile(BuildContext context, String label, String value, String sub, Color color) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600, color: context.textSub)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: color)),
            ),
            const SizedBox(height: 2),
            Text(sub, style: TextStyle(fontSize: 9.5, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      );

  Widget _buildAiResult(BuildContext context, ProductProfitAiResult res, Color accent) {
    final statusColor = switch (res.status) {
      'rugi' => AppColors.error,
      'tipis' => const Color(0xFFD97706),
      'tinggi' => const Color(0xFF2563EB),
      _ => AppColors.success,
    };
    final statusLabel = switch (res.status) {
      'rugi' => 'Rugi / Impas',
      'tipis' => 'Margin Tipis',
      'tinggi' => 'Margin Tinggi',
      _ => 'Margin Sehat',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
          decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(7)),
          child: Text(statusLabel, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: context.isDark ? Color.lerp(statusColor, Colors.white, 0.24)! : statusColor)),
        ),
        const SizedBox(height: 6),
        Text(res.verdict, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: context.textMain, height: 1.35)),
        if (res.recommendedPrice != null && res.recommendedPrice! > 0) ...[
          const SizedBox(height: 5),
          Text('Saran Harga: ${CurrencyFormatter.format(res.recommendedPrice!)}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: accent)),
        ],
        if (res.tips.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(res.tips, style: TextStyle(fontSize: 11, color: context.textSub, height: 1.3)),
        ],
      ],
    );
  }
}
