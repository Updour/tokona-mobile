import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tokona/core/services/whatsapp_service.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/settings/data/daos/tokona_ai_dao.dart';

class AiKasbonWaDraftSheet extends StatefulWidget {
  final String customerName;
  final String? customerPhone;
  final double unpaidAmount;
  final int overdueCount;

  const AiKasbonWaDraftSheet({
    super.key,
    required this.customerName,
    this.customerPhone,
    required this.unpaidAmount,
    this.overdueCount = 0,
  });

  static Future<void> show(
    BuildContext context, {
    required String customerName,
    String? customerPhone,
    required double unpaidAmount,
    int overdueCount = 0,
  }) =>
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => AiKasbonWaDraftSheet(
          customerName: customerName,
          customerPhone: customerPhone,
          unpaidAmount: unpaidAmount,
          overdueCount: overdueCount,
        ),
      );

  @override
  State<AiKasbonWaDraftSheet> createState() => _AiKasbonWaDraftSheetState();
}

class _AiKasbonWaDraftSheetState extends State<AiKasbonWaDraftSheet> {
  String _tone = 'sopan';

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final score = TokonaAiDao.scoreKasbon(overdueCount: widget.overdueCount, unpaidAmount: widget.unpaidAmount);
    final scoreColor = score.level == 'high' ? const Color(0xFFEF4444) : (score.level == 'mid' ? const Color(0xFFF59E0B) : const Color(0xFF10B981));
    final message = TokonaAiDao.buildKasbonWaDraft(customerName: widget.customerName, amount: widget.unpaidAmount, tone: _tone);

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Draft Tagih WA', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
                    Text('${widget.customerName} • ${CurrencyFormatter.format(widget.unpaidAmount)}', style: TextStyle(fontSize: 11.5, color: context.textSub)),
                  ]),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: scoreColor.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(8)),
                  child: Text(score.label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: scoreColor)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final t in [('sopan', 'Sopan'), ('pengingat', 'Pengingat'), ('tegas', 'Tegas')])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onTap: () => setState(() => _tone = t.$1),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: _tone == t.$1 ? accent.withValues(alpha: isDark ? 0.22 : 0.12) : context.subtleBg,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: _tone == t.$1 ? accent : border),
                        ),
                        child: Text(t.$2, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: _tone == t.$1 ? accent : context.textSub)),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(13), border: Border.all(color: border)),
              child: Text(message, style: TextStyle(fontSize: 12.5, color: context.textMain, height: 1.4)),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: message));
                      AppToast.showSuccess(context, 'Pesan tagihan disalin');
                    },
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 11), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    child: const Text('Salin Pesan', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      if (widget.customerPhone != null && widget.customerPhone!.isNotEmpty) {
                        WhatsAppService.sendReceipt(phone: widget.customerPhone!, message: message);
                      } else {
                        Clipboard.setData(ClipboardData(text: message));
                        AppToast.showSuccess(context, 'No. HP kosong — pesan disalin');
                      }
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 11), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                    child: const Text('Kirim WA', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
