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
  bool _enabled = false;
  bool _loading = false;
  ProductProfitAiResult? _result;
  String? _error;

  Future<void> _toggleAi(bool? val) async {
    final next = val ?? false;
    setState(() {
      _enabled = next;
      _error = null;
    });
    if (next && _result == null && !_loading) {
      await _runAnalysis();
    }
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
        if (res == null) _error = 'Gagal memuat analisis AI.';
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
    final estProfit = p.stockBase * p.marginPerBaseUnit;
    final stockStr = p.stockBase % 1 == 0 ? p.stockBase.toInt().toString() : p.stockBase.toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.isDark ? Colors.white12 : AppColors.border.withValues(alpha: 0.8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.25 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: context.primaryColor.withValues(alpha: context.isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.auto_awesome_rounded, size: 16, color: context.primaryColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Evaluasi Untung & AI', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: context.textMain)),
                    Text(
                      '$stockStr ${p.baseUnit} • Est. Untung ${CurrencyFormatter.format(estProfit)} (${p.marginPercentage.toStringAsFixed(1)}%)',
                      style: TextStyle(fontSize: 11, color: context.textSub),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Checkbox(
                value: _enabled,
                onChanged: _toggleAi,
                visualDensity: VisualDensity.compact,
                activeColor: context.primaryColor,
              ),
            ],
          ),
          if (_enabled) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: context.subtleBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: _loading
                  ? Row(
                      children: [
                        SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: context.primaryColor)),
                        const SizedBox(width: 8),
                        Text('Menganalisis kelayakan harga & untung...', style: TextStyle(fontSize: 11.5, color: context.textSub)),
                      ],
                    )
                  : _error != null
                      ? Row(
                          children: [
                            const Icon(Icons.info_outline_rounded, size: 15, color: Color(0xFFD97706)),
                            const SizedBox(width: 6),
                            Expanded(child: Text(_error!, style: TextStyle(fontSize: 11.5, color: context.textSub))),
                            TextButton(onPressed: _runAnalysis, child: const Text('Coba', style: TextStyle(fontSize: 11))),
                          ],
                        )
                      : _result != null
                          ? _buildAiResult(context, _result!)
                          : const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAiResult(BuildContext context, ProductProfitAiResult res) {
    final Color statusColor = switch (res.status) {
      'rugi' => AppColors.error,
      'tipis' => const Color(0xFFD97706),
      'tinggi' => const Color(0xFF2563EB),
      _ => AppColors.success,
    };
    final String statusLabel = switch (res.status) {
      'rugi' => 'Rugi / Impas',
      'tipis' => 'Margin Tipis',
      'tinggi' => 'Margin Tinggi',
      _ => 'Margin Sehat',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(statusLabel, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: statusColor)),
            ),
            InkWell(
              onTap: _runAnalysis,
              child: Icon(Icons.refresh_rounded, size: 16, color: context.textSub),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(res.verdict, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.textMain, height: 1.35)),
        if (res.recommendedPrice != null && res.recommendedPrice! > 0) ...[
          const SizedBox(height: 5),
          Text(
            'Saran Harga Jual: ${CurrencyFormatter.format(res.recommendedPrice!)}',
            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: context.primaryColor),
          ),
        ],
        if (res.tips.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(res.tips, style: TextStyle(fontSize: 11, color: context.textSub, height: 1.3)),
        ],
      ],
    );
  }
}
