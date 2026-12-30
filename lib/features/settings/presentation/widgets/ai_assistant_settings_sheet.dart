import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/settings/presentation/controllers/ai_assistant_settings_controller.dart';

class AiAssistantSettingsSheet extends ConsumerWidget {
  const AiAssistantSettingsSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useRootNavigator: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const AiAssistantSettingsSheet(),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(aiAssistantSettingsProvider);
    final notifier = ref.read(aiAssistantSettingsProvider.notifier);
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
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
                      Text('Asisten AI Tokona', style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: context.textMain)),
                      Text('Atur fitur AI mana saja yang ingin diaktifkan', style: TextStyle(fontSize: 11, color: context.textSub)),
                    ],
                  ),
                ),
                IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close_rounded, color: context.textSub)),
              ],
            ),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                physics: const BouncingScrollPhysics(),
                children: [
                  _tile(context, border, 'Aktifkan Asisten AI', 'Master toggle seluruh fitur AI offline/cerdas', s.masterEnabled, (v) => notifier.update((c) => c.copyWith(masterEnabled: v)), highlight: true),
                  if (s.masterEnabled) ...[
                    const SizedBox(height: 8),
                    _tile(context, border, 'Tombol Asisten di Beranda', 'Akses cepat Kasir, Analisa & Restok (@produk #pelanggan)', s.copilotEnabled, (v) => notifier.update((c) => c.copyWith(copilotEnabled: v))),
                    _tile(context, border, 'Briefing Harian di Beranda', 'Ringkasan omset, stok kritis & kasbon telat', s.dailyBriefing, (v) => notifier.update((c) => c.copyWith(dailyBriefing: v))),
                    _tile(context, border, 'Auto-Draft Daftar Belanja', 'Kumpulkan produk bakal habis + estimasi modal', s.autoRestockDraft, (v) => notifier.update((c) => c.copyWith(autoRestockDraft: v))),
                    if (s.autoRestockDraft)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Text('Target stok habis:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: context.textSub)),
                            const SizedBox(width: 8),
                            ...[3, 7, 14].map((d) {
                              final active = s.restockHorizonDays == d;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: GestureDetector(
                                  onTap: () => notifier.update((c) => c.copyWith(restockHorizonDays: d)),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: active ? accent.withValues(alpha: isDark ? 0.22 : 0.12) : context.subtleBg,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: active ? accent : border),
                                    ),
                                    child: Text('$d hr', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: active ? accent : context.textSub)),
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    _tile(context, border, 'Rekomendasi Upsell Kasir', 'Chip "Sering dibeli bareng" di Keranjang POS', s.posUpsell, (v) => notifier.update((c) => c.copyWith(posUpsell: v))),
                    _tile(context, border, 'Skor & Draft WA Kasbon', 'Nilai disiplin bayar pelanggan & pesan tagihan', s.kasbonScore, (v) => notifier.update((c) => c.copyWith(kasbonScore: v))),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(13), border: Border.all(color: border)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Target Margin Produk (${s.targetMarginPct.toStringAsFixed(0)}%)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: context.textMain)),
                          const SizedBox(height: 2),
                          Text('Rumus: HPP / (1 − Margin%) • dipakai di Detail Produk', style: TextStyle(fontSize: 10, color: context.textSub)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [10.0, 15.0, 20.0, 25.0, 30.0].map((m) {
                              final active = (s.targetMarginPct - m).abs() < 0.1;
                              return GestureDetector(
                                onTap: () => notifier.update((c) => c.copyWith(targetMarginPct: m)),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: active ? accent.withValues(alpha: isDark ? 0.22 : 0.12) : context.surfaceColor,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: active ? accent : border),
                                  ),
                                  child: Text('${m.toInt()}%', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: active ? accent : context.textSub)),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Text('Pembulatan:', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: context.textSub)),
                              const SizedBox(width: 8),
                              ...[0, 100, 500, 1000].map((step) {
                                final active = s.priceRoundingStep == step;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: GestureDetector(
                                    onTap: () => notifier.update((c) => c.copyWith(priceRoundingStep: step)),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: active ? accent.withValues(alpha: isDark ? 0.22 : 0.12) : context.surfaceColor,
                                        borderRadius: BorderRadius.circular(7),
                                        border: Border.all(color: active ? accent : border),
                                      ),
                                      child: Text(step == 0 ? 'Pas' : 'Rp$step', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: active ? accent : context.textSub)),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, Color border, String title, String subtitle, bool value, ValueChanged<bool> onChanged, {bool highlight = false}) => Container(
        margin: const EdgeInsets.only(bottom: 7),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: highlight ? AppColors.primary.withValues(alpha: context.isDark ? 0.16 : 0.08) : context.subtleBg,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: highlight ? AppColors.primary.withValues(alpha: 0.35) : border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain)),
                  Text(subtitle, style: TextStyle(fontSize: 10.5, color: context.textSub)),
                ],
              ),
            ),
            Transform.scale(scale: 0.86, child: Switch(value: value, onChanged: onChanged)),
          ],
        ),
      );
}
