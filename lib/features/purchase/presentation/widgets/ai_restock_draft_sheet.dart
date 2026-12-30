import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/settings/data/daos/tokona_ai_dao.dart';
import 'package:tokona/features/settings/presentation/controllers/ai_assistant_settings_controller.dart';
import 'package:url_launcher/url_launcher.dart';

class AiRestockDraftSheet extends ConsumerStatefulWidget {
  const AiRestockDraftSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const AiRestockDraftSheet(),
      );

  @override
  ConsumerState<AiRestockDraftSheet> createState() => _AiRestockDraftSheetState();
}

class _AiRestockDraftSheetState extends ConsumerState<AiRestockDraftSheet> {
  bool _loading = true;
  List<RestockSuggestionItem> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    final horizon = ref.read(aiAssistantSettingsProvider).restockHorizonDays;
    final db = await AppDatabase.instance.database;
    final list = await const TokonaAiDao().getRestockSuggestions(db, storeId: storeId, horizonDays: horizon);
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  String _buildText() {
    final storeName = ref.read(authProvider).currentStore?.name ?? 'Tokona';
    final total = _items.fold<double>(0, (s, e) => s + e.estimatedCost);
    final lines = [
      'Daftar Belanja Restok $storeName',
      ..._items.map((e) => '- ${e.name}: ${e.suggestedQty} ${e.baseUnit} (est. ${CurrencyFormatter.format(e.estimatedCost)})'),
      'Total Estimasi Modal: ${CurrencyFormatter.format(total)}',
    ];
    return lines.join('\n');
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _buildText()));
    if (mounted) AppToast.showSuccess(context, 'Daftar belanja disalin');
  }

  Future<void> _sendWa() async {
    final uri = Uri.parse('https://api.whatsapp.com/send?text=${Uri.encodeComponent(_buildText())}');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) await _copy();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final amber = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    final red = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    final horizon = ref.watch(aiAssistantSettingsProvider).restockHorizonDays;
    final totalEst = _items.fold<double>(0, (s, e) => s + e.estimatedCost);

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Draft Belanja Cerdas', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: context.textMain)),
                      Text('Prediksi habis dalam $horizon hari • target stok 14 hr', style: TextStyle(fontSize: 11, color: context.textSub)),
                    ],
                  ),
                ),
                IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close_rounded, color: context.textSub)),
              ],
            ),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))
            else if (_items.isEmpty)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14)),
                child: Text('Semua stok masih aman untuk $horizon hari ke depan.', style: TextStyle(fontSize: 12.5, color: context.textSub), textAlign: TextAlign.center),
              )
            else ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(color: accent.withValues(alpha: isDark ? 0.16 : 0.08), borderRadius: BorderRadius.circular(14), border: Border.all(color: accent.withValues(alpha: 0.28))),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${_items.length} produk perlu restok', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain)),
                    Text('Est. ${CurrencyFormatter.format(totalEst)}', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: accent)),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 7),
                  itemBuilder: (context, i) {
                    final it = _items[i];
                    final urgentColor = it.daysLeft <= 2 ? red : amber;
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(13), border: Border.all(color: border)),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(it.name, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 2),
                                Text(
                                  'Sisa ${it.currentStock.toStringAsFixed(0)} ${it.baseUnit} • ${it.daysLeft <= 0 ? 'Habis / Kritis' : 'Habis ~${it.daysLeft} hr'}',
                                  style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: urgentColor),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('+${it.suggestedQty} ${it.baseUnit}', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: accent)),
                              Text(CurrencyFormatter.format(it.estimatedCost), style: TextStyle(fontSize: 10.5, color: context.textSub)),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _copy,
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 11), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                      child: const Text('Salin Daftar', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _sendWa,
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 11), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                      child: const Text('Kirim WA', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
