import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';

class PackagingInfoDialog {
  PackagingInfoDialog._();

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _PackagingInfoSheet(),
    );
  }
}

class _PackagingInfoSheet extends StatefulWidget {
  const _PackagingInfoSheet();

  @override
  State<_PackagingInfoSheet> createState() => _PackagingInfoSheetState();
}

class _PackagingInfoSheetState extends State<_PackagingInfoSheet> {
  int? _expandedIndex = 0;

  final List<Map<String, String>> _items = const [
    {
      'title': 'Apa itu Satuan Kemasan Bertingkat?',
      'desc': 'Fitur untuk menjual satu produk dalam berbagai wujud/kemasan tanpa membuat data barang ganda. rokok dijual bungkus dan slop, atau mi instan dijual pcs dan kardus/dus.',
    },
    {
      'title': 'Bagaimana Pengurangan Stoknya?',
      'desc': 'Stok selalu dipusatkan pada Satuan Dasar. Jika 1 Dus (isi 40 Pcs) terjual di kasir, stok dasar otomatis berkurang 40 Pcs. Anda tidak perlu repot konversi manual.',
    },
    {
      'title': 'Perhitungan Modal HPP & Laba',
      'desc': 'HPP kemasan dihitung otomatis dari (HPP Satuan Dasar × Isi Konversi). Keuntungan dan laporan laba kotor toko tetap tercatat sangat akurat.',
    },
    {
      'title': 'Barcode Khusus Kemasan',
      'desc': 'Tiap kemasan bisa memiliki barcode sendiri. Saat kasir scan barcode dus, kasir langsung mencatat penjualan dus tanpa salah hitung.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : AppColors.border;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: accent.withValues(alpha: isDark ? 0.18 : 0.12), borderRadius: BorderRadius.circular(10)),
                  child: Icon(Icons.inventory_2_outlined, color: accent, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Panduan Satuan Kemasan', style: AppTypography.headingSmall.copyWith(fontSize: 15.5, color: context.textMain)),
                      Text('Pelajari sistem multi-kemasan Tokona', style: AppTypography.bodySmall.copyWith(color: context.textSub)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: List.generate(_items.length, (i) {
                    final item = _items[i];
                    final isExp = _expandedIndex == i;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      decoration: BoxDecoration(
                        color: context.subtleBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isExp ? accent.withValues(alpha: 0.45) : border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          InkWell(
                            onTap: () => setState(() => _expandedIndex = isExp ? null : i),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      item['title']!,
                                      style: AppTypography.labelMedium.copyWith(fontSize: 12.5, color: isExp ? accent : context.textMain),
                                    ),
                                  ),
                                  Icon(
                                    isExp ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                                    size: 18,
                                    color: isExp ? accent : context.textSub,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (isExp) ...[
                            Divider(height: 1, color: border),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                              child: Text(item['desc']!, style: AppTypography.bodySmall.copyWith(height: 1.4, color: context.textSub)),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: const Text('Mengerti', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
