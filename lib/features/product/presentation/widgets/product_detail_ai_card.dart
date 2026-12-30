import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/product/data/services/product_photo_ai_service.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';

class ProductDetailAiCard extends StatefulWidget {
  final ProductModel product;

  const ProductDetailAiCard({super.key, required this.product});

  @override
  State<ProductDetailAiCard> createState() => _ProductDetailAiCardState();
}

class _ProductDetailAiCardState extends State<ProductDetailAiCard> {
  bool _loading = false;
  ProductProfitAiResult? _result;
  String? _error;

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
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final green = isDark ? const Color(0xFF4ADE80) : AppColors.success;
    final estRev = (p.stockBase > 0 ? p.stockBase : 0) * p.baseSellingPrice;
    final estProfit = (p.stockBase > 0 ? p.stockBase : 0) * p.marginPerBaseUnit;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border, width: 0.9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(10)),
                child: Icon(Icons.auto_awesome_rounded, size: 17, color: accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Estimasi & Analisis AI', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: context.textMain)),
                    Text('Potensi stok & saran harga Gemini', style: TextStyle(fontSize: 10.5, color: context.textSub)),
                  ],
                ),
              ),
              Material(
                color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.10),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: _loading ? null : _runAnalysis,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6.5),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_loading)
                          SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2, color: accent))
                        else
                          Icon(_result == null ? Icons.auto_awesome_rounded : Icons.refresh_rounded, size: 13.5, color: accent),
                        const SizedBox(width: 5),
                        Text(_loading ? 'Cek...' : (_result == null ? 'Analisa AI' : 'Ulangi'), style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: accent)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(child: _statBox(context, 'Potensi Jual', CurrencyFormatter.format(estRev), context.textMain, border)),
              const SizedBox(width: 8),
              Expanded(child: _statBox(context, 'Est. Laba (${p.marginPercentage.toStringAsFixed(0)}%)', CurrencyFormatter.format(estProfit), green, border)),
            ],
          ),
          if (_error != null || _result != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border, width: 0.8)),
              child: _error != null
                  ? Row(children: [
                      const Icon(Icons.info_outline_rounded, size: 15, color: Color(0xFFD97706)),
                      const SizedBox(width: 6),
                      Expanded(child: Text(_error!, style: TextStyle(fontSize: 11.5, color: context.textSub))),
                    ])
                  : _buildAiResult(context, _result!, accent),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statBox(BuildContext context, String label, String value, Color valColor, Color border) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(11), border: Border.all(color: border, width: 0.8)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(fontSize: 10, color: context.textSub, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(value, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: valColor))),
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
