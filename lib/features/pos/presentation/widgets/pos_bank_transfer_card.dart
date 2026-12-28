import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/payment/domain/models/payment_account_model.dart';
import 'package:url_launcher/url_launcher.dart';

class PosBankTransferCard extends StatefulWidget {
  final PaymentAccountModel account;
  final NumberFormat currency;
  final double? amount;
  final VoidCallback? onSavePendingTransfer;

  const PosBankTransferCard({super.key, required this.account, required this.currency, this.amount, this.onSavePendingTransfer});

  @override
  State<PosBankTransferCard> createState() => _PosBankTransferCardState();
}

class _PosBankTransferCardState extends State<PosBankTransferCard> {
  bool _useUniqueCode = false;
  late final int _uniqueCode = 101 + (DateTime.now().millisecondsSinceEpoch % 899);

  double? get _displayAmount {
    final base = widget.amount;
    if (base == null || base <= 0) return base;
    return _useUniqueCode ? base + _uniqueCode : base;
  }

  @override
  Widget build(BuildContext context) {
    final account = widget.account;
    final currency = widget.currency;
    final amount = _displayAmount;
    final onSavePendingTransfer = widget.onSavePendingTransfer;
    final isDark = context.isDark;
    final accent = account.type == 'ewallet'
        ? const Color(0xFF0D9488)
        : const Color(0xFF2563EB);
    final bgColor = accent.withValues(alpha: isDark ? 0.14 : 0.06);
    final borderColor = accent.withValues(alpha: isDark ? 0.4 : 0.24);
    final hasNumber = account.accountNumber != null && account.accountNumber!.trim().isNotEmpty;
    final typeLabel = account.type == 'ewallet'
        ? 'E-Wallet'
        : (account.type == 'qris' ? 'QRIS' : 'Transfer Bank');

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  account.type == 'ewallet'
                      ? Icons.account_balance_wallet_rounded
                      : (account.type == 'qris'
                          ? Icons.qr_code_2_rounded
                          : Icons.account_balance_rounded),
                  size: 18,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: context.textMain,
                      ),
                    ),
                    Text(
                      typeLabel,
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: accent),
                    ),
                  ],
                ),
              ),
              if (amount != null && amount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(
                    currency.format(amount),
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: accent),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (hasNumber)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor.withValues(alpha: 0.6)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          account.type == 'ewallet' ? 'Nomor E-Wallet' : 'Nomor Rekening',
                          style: TextStyle(fontSize: 10.5, color: context.textSub),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          account.accountNumber!,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                            color: context.textMain,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: accent.withValues(alpha: isDark ? 0.24 : 0.12),
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: account.accountNumber!));
                        HapticFeedback.lightImpact();
                        AppToast.showSuccess(context, 'Nomor rekening disalin');
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.copy_rounded, size: 14, color: accent),
                            const SizedBox(width: 4),
                            Text(
                              'Salin',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: accent),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Text(
              'Nomor rekening belum diatur. Lengkapi di menu Metode Pembayaran & Bank.',
              style: TextStyle(fontSize: 11.5, color: context.textSub),
            ),
          if ((account.holderName != null && account.holderName!.trim().isNotEmpty) || (amount != null && amount > 0)) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (account.holderName != null && account.holderName!.trim().isNotEmpty) ...[
                  Icon(Icons.person_outline_rounded, size: 14, color: context.textSub),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      'a.n. ${account.holderName}',
                      style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: context.textSub),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ] else
                  const Spacer(),
                if (amount != null && amount > 0) ...[
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _useUniqueCode = !_useUniqueCode),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: (_useUniqueCode ? const Color(0xFF0284C7) : context.textSub).withValues(alpha: isDark ? 0.22 : 0.10),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _useUniqueCode ? '+Rp$_uniqueCode' : 'Kode Unik',
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: _useUniqueCode ? const Color(0xFF0284C7) : context.textSub),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (onSavePendingTransfer != null) ...[
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: onSavePendingTransfer,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD97706).withValues(alpha: isDark ? 0.22 : 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.schedule_rounded, size: 12, color: Color(0xFFD97706)),
                            SizedBox(width: 4),
                            Text('Menunggu Bayar', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFFD97706))),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _shareBillToWhatsApp(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16A34A).withValues(alpha: isDark ? 0.22 : 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.send_rounded, size: 12, color: Color(0xFF16A34A)),
                          SizedBox(width: 4),
                          Text('Kirim Tagihan', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF16A34A))),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (onSavePendingTransfer != null && amount != null && amount > 0) ...[
              const SizedBox(height: 6),
              Text(
                _useUniqueCode
                    ? 'Termasuk kode unik +Rp$_uniqueCode agar auto-lunas akurat. Ketuk "Menunggu Bayar" untuk simpan.'
                    : 'Ketuk "Menunggu Bayar" untuk simpan sebagai Menunggu Transfer. Otomatis lunas saat notifikasi bank masuk.',
                style: TextStyle(fontSize: 10.5, color: context.textSub),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _shareBillToWhatsApp(BuildContext context) async {
    final account = widget.account;
    final currency = widget.currency;
    final amount = _displayAmount;
    final buffer = StringBuffer()
      ..writeln('Halo, berikut total tagihan pesanan Anda:')
      ..writeln('Total: ${currency.format(amount ?? 0)}')
      ..writeln('Bank/E-Wallet: ${account.name}');
    if (account.accountNumber != null && account.accountNumber!.trim().isNotEmpty) {
      buffer.writeln('No. Rek: ${account.accountNumber}');
    }
    if (account.holderName != null && account.holderName!.trim().isNotEmpty) {
      buffer.writeln('a.n. ${account.holderName}');
    }
    buffer.write('Mohon kirim bukti transfer setelah membayar. Terima kasih.');
    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(buffer.toString())}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      await Clipboard.setData(ClipboardData(text: buffer.toString()));
      if (context.mounted) AppToast.showSuccess(context, 'Rincian tagihan disalin ke clipboard');
    }
  }
}
