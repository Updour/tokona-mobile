import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/payment/domain/models/payment_account_model.dart';
import 'package:tokona/features/settings/presentation/controllers/app_preferences_controller.dart';
import 'package:url_launcher/url_launcher.dart';

class PosBankTransferCard extends ConsumerStatefulWidget {
  final PaymentAccountModel account;
  final NumberFormat currency;
  final double? amount;
  final VoidCallback? onSavePendingTransfer;

  const PosBankTransferCard({super.key, required this.account, required this.currency, this.amount, this.onSavePendingTransfer});

  @override
  ConsumerState<PosBankTransferCard> createState() => _PosBankTransferCardState();
}

class _PosBankTransferCardState extends ConsumerState<PosBankTransferCard> {
  bool? _manualToggle;
  late final int _seed = DateTime.now().millisecondsSinceEpoch;

  int _uniqueDelta(int maxCode) => 1 + (_seed % (maxCode > 0 ? maxCode : 99));

  double? _displayAmount(String mode, int maxCode, bool active) {
    final base = widget.amount;
    if (base == null || base <= 0 || !active || mode == 'off') return base;
    final code = _uniqueDelta(maxCode);
    if (mode == 'subtract') return (base - code).clamp(0.0, double.infinity);
    return base + code;
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(appPreferencesProvider);
    final mode = prefs.uniqueCodeMode;
    final maxCode = prefs.uniqueCodeMax;
    final isActive = mode != 'off' && (_manualToggle ?? true);
    final code = _uniqueDelta(maxCode);
    final amount = _displayAmount(mode, maxCode, isActive);
    final account = widget.account;
    final isDark = context.isDark;
    final accent = account.type == 'ewallet' ? const Color(0xFF0D9488) : const Color(0xFF2563EB);
    final accentFg = isDark ? Color.lerp(accent, Colors.white, 0.28)! : accent;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final hasNumber = account.accountNumber != null && account.accountNumber!.trim().isNotEmpty;
    final hasHolder = account.holderName != null && account.holderName!.trim().isNotEmpty;
    final typeLabel = account.type == 'ewallet' ? 'E-Wallet' : (account.type == 'qris' ? 'QRIS' : 'Transfer Bank');

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.14 : 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: isDark ? 0.36 : 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(10)),
                child: Icon(account.type == 'ewallet' ? Icons.account_balance_wallet_rounded : (account.type == 'qris' ? Icons.qr_code_2_rounded : Icons.account_balance_rounded), size: 17, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(account.name, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(typeLabel, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: accentFg)),
                ]),
              ),
              if (amount != null && amount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(color: context.surfaceColor, borderRadius: BorderRadius.circular(9), border: Border.all(color: accent.withValues(alpha: 0.28))),
                  child: Text(widget.currency.format(amount), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: accentFg)),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (hasNumber)
            Container(
              padding: const EdgeInsets.fromLTRB(12, 9, 9, 9),
              decoration: BoxDecoration(color: context.surfaceColor, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(hasHolder ? '${account.type == 'ewallet' ? 'E-Wallet' : 'Rekening'} • a.n. ${account.holderName!.trim()}' : (account.type == 'ewallet' ? 'Nomor E-Wallet' : 'Nomor Rekening'), style: TextStyle(fontSize: 10, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(account.accountNumber!, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: 0.6, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: accent.withValues(alpha: isDark ? 0.22 : 0.10),
                    borderRadius: BorderRadius.circular(9),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(9),
                      onTap: () { Clipboard.setData(ClipboardData(text: account.accountNumber!)); HapticFeedback.lightImpact(); AppToast.showSuccess(context, 'Nomor rekening disalin'); },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.copy_rounded, size: 13, color: accentFg), const SizedBox(width: 4), Text('Salin', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accentFg))]),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Text('Nomor rekening belum diatur di menu Metode Pembayaran.', style: TextStyle(fontSize: 11.5, color: context.textSub)),
          if (amount != null && amount > 0) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (widget.onSavePendingTransfer != null) ...[
                  Expanded(child: _actionBtn(context, icon: Icons.schedule_rounded, label: 'Menunggu Bayar', color: const Color(0xFFD97706), onTap: widget.onSavePendingTransfer!)),
                  const SizedBox(width: 8),
                ],
                Expanded(child: _actionBtn(context, icon: Icons.send_rounded, label: 'Kirim Tagihan', color: const Color(0xFF16A34A), onTap: () => _shareBillToWhatsApp(context, amount))),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (mode != 'off')
                  InkWell(
                    borderRadius: BorderRadius.circular(7),
                    onTap: () => setState(() => _manualToggle = !isActive),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                      decoration: BoxDecoration(color: (isActive ? const Color(0xFF0284C7) : context.textSub).withValues(alpha: isDark ? 0.22 : 0.10), borderRadius: BorderRadius.circular(7)),
                      child: Text(isActive ? (mode == 'subtract' ? '-Rp$code aktif' : '+Rp$code aktif') : 'Kode Unik Off', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isActive ? (isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7)) : context.textSub)),
                    ),
                  )
                else
                  Text('Nominal pas', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: context.textSub)),
                const SizedBox(width: 8),
                Expanded(child: Text('Auto-lunas saat notif bank masuk', style: TextStyle(fontSize: 10, color: context.textSub), textAlign: TextAlign.end, maxLines: 1, overflow: TextOverflow.ellipsis)),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _actionBtn(BuildContext context, {required IconData icon, required String label, required Color color, required VoidCallback onTap}) {
    final isDark = context.isDark;
    final fg = isDark ? Color.lerp(color, Colors.white, 0.28)! : color;
    return Material(
      color: color.withValues(alpha: isDark ? 0.20 : 0.11),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8.5, horizontal: 8),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: color.withValues(alpha: isDark ? 0.36 : 0.24), width: 0.8)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(icon, size: 13.5, color: fg), const SizedBox(width: 5), Flexible(child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg), maxLines: 1, overflow: TextOverflow.ellipsis))]),
        ),
      ),
    );
  }

  Future<void> _shareBillToWhatsApp(BuildContext context, double amount) async {
    final account = widget.account;
    final buffer = StringBuffer()
      ..writeln('Halo, berikut total tagihan pesanan Anda:')
      ..writeln('Total: ${widget.currency.format(amount)}')
      ..writeln('Bank/E-Wallet: ${account.name}');
    if (account.accountNumber?.trim().isNotEmpty == true) buffer.writeln('No. Rek: ${account.accountNumber}');
    if (account.holderName?.trim().isNotEmpty == true) buffer.writeln('a.n. ${account.holderName}');
    buffer.write('Mohon kirim bukti transfer setelah membayar. Terima kasih.');
    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(buffer.toString())}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      await Clipboard.setData(ClipboardData(text: buffer.toString()));
      if (context.mounted) AppToast.showSuccess(context, 'Rincian tagihan disalin');
    }
  }
}
