import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/report/data/daos/financial_statement_dao.dart';
import 'package:tokona/features/report/data/services/accounting_ai_service.dart';
import 'package:tokona/features/report/domain/models/accounting_journal_models.dart';

class _ChatBubble {
  final bool isUser;
  final String text;
  const _ChatBubble({required this.isUser, required this.text});
}

class AccountingAiView extends StatefulWidget {
  final String storeName;
  final String periodLabel;
  final ProfitLossData pl;
  final BalanceSheetData bs;
  final List<TrialBalanceRow> trialBalance;
  final double taxRatePct;

  const AccountingAiView({
    super.key,
    required this.storeName,
    required this.periodLabel,
    required this.pl,
    required this.bs,
    required this.trialBalance,
    required this.taxRatePct,
  });

  @override
  State<AccountingAiView> createState() => _AccountingAiViewState();
}

class _AccountingAiViewState extends State<AccountingAiView> {
  final _ctrl = TextEditingController();
  final _messages = <_ChatBubble>[];
  bool _sending = false;

  static const _prompts = [
    'Analisa kesehatan toko saya',
    'Aman tidak ambil prive?',
    'Saran hemat biaya toko',
    'Hitung persiapan pajak',
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send(String q) async {
    final text = q.trim();
    if (text.isEmpty || _sending) return;
    _ctrl.clear();
    final anomalies = AccountingAiService.detectAnomalies(
      pl: widget.pl,
      bs: widget.bs,
      trialBalance: widget.trialBalance,
    );
    setState(() {
      _messages.add(_ChatBubble(isUser: true, text: text));
      _sending = true;
    });
    final reply = await AccountingAiService.askAi(
      question: text,
      storeName: widget.storeName,
      periodLabel: widget.periodLabel,
      pl: widget.pl,
      bs: widget.bs,
      taxRatePct: widget.taxRatePct,
      anomalies: anomalies,
    );
    if (!mounted) return;
    setState(() {
      _messages.add(_ChatBubble(isUser: false, text: reply));
      _sending = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final green = isDark ? const Color(0xFF34D399) : const Color(0xFF059669);
    final amber = isDark ? const Color(0xFFFBBF24) : const Color(0xFFD97706);
    final red = isDark ? const Color(0xFFF87171) : const Color(0xFFDC2626);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final anomalies = AccountingAiService.detectAnomalies(
      pl: widget.pl,
      bs: widget.bs,
      trialBalance: widget.trialBalance,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('DETEKSI OTOMATIS (OFFLINE)', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6)),
        const SizedBox(height: 8),
        if (anomalies.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: green.withValues(alpha: isDark ? 0.14 : 0.08), borderRadius: BorderRadius.circular(13), border: Border.all(color: green.withValues(alpha: 0.30))),
            child: Text('Semua indikator keuangan terlihat sehat & seimbang.', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: green)),
          )
        else
          ...anomalies.map((a) {
            final c = a.isCritical ? red : amber;
            return Container(
              margin: const EdgeInsets.only(bottom: 7),
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: c.withValues(alpha: isDark ? 0.14 : 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: c.withValues(alpha: 0.30))),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c)),
                  const SizedBox(height: 2),
                  Text(a.detail, style: TextStyle(fontSize: 11, color: context.textSub)),
                ],
              ),
            );
          }),
        const SizedBox(height: 14),
        Text('TANYA AI AKUNTANSI', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _prompts
              .map((p) => GestureDetector(
                    onTap: () => _send(p),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(99), border: Border.all(color: border)),
                      child: Text(p, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: accent)),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 12),
        if (_messages.isNotEmpty)
          ..._messages.map((m) => Align(
                alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  constraints: const BoxConstraints(maxWidth: 300),
                  decoration: BoxDecoration(
                    color: m.isUser ? AppColors.primary : context.subtleBg,
                    borderRadius: BorderRadius.circular(13),
                    border: m.isUser ? null : Border.all(color: border),
                  ),
                  child: Text(m.text, style: TextStyle(fontSize: 12, color: m.isUser ? Colors.white : context.textMain, height: 1.38)),
                ),
              )),
        if (_sending)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text('AI sedang menganalisa data...', style: TextStyle(fontSize: 11.5, fontStyle: FontStyle.italic, color: context.textSub)),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ctrl,
                style: TextStyle(fontSize: 12.5, color: context.textMain),
                onSubmitted: _send,
                decoration: InputDecoration(
                  hintText: 'Tanya seputar laba, biaya, pajak...',
                  hintStyle: TextStyle(fontSize: 12, color: context.textSub),
                  filled: true,
                  fillColor: context.subtleBg,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _sending ? null : () => _send(_ctrl.text),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                minimumSize: Size.zero,
              ),
              child: const Text('Kirim', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ],
    );
  }
}
