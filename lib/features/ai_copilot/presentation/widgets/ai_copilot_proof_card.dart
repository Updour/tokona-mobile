import 'dart:io';
import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';

class PendingTransferInvoice {
  final String id;
  final String invoiceNumber;
  final String customerName;
  final double amount;
  final String paymentMethod;

  const PendingTransferInvoice({
    required this.id,
    required this.invoiceNumber,
    required this.customerName,
    required this.amount,
    required this.paymentMethod,
  });
}

class AiCopilotProofCard extends StatelessWidget {
  final String imagePath;
  final List<PendingTransferInvoice> pendingInvoices;
  final ValueChanged<PendingTransferInvoice> onMarkPaid;
  final VoidCallback onDismiss;

  const AiCopilotProofCard({
    super.key,
    required this.imagePath,
    required this.pendingInvoices,
    required this.onMarkPaid,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.file(
            File(imagePath),
            height: 110,
            width: 180,
            fit: BoxFit.cover,
            cacheWidth: 360,
            errorBuilder: (_, _, _) => Container(
              height: 60,
              width: 160,
              color: context.surfaceColor,
              alignment: Alignment.center,
              child: Text('Foto tidak terbaca', style: TextStyle(fontSize: 11, color: context.textSub)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        if (pendingInvoices.isEmpty)
          Text(
            'Tidak ada tagihan Menunggu Transfer saat ini. Foto tetap tampil di chat.',
            style: TextStyle(fontSize: 11, color: context.textSub),
          )
        else ...[
          Text('Pilih tagihan untuk dilunasi & simpan bukti:', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: context.textSub)),
          const SizedBox(height: 6),
          ...pendingInvoices.map((inv) => Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(color: context.surfaceColor, borderRadius: BorderRadius.circular(10), border: Border.all(color: border)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${inv.invoiceNumber} • ${inv.customerName}',
                            style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: context.textMain),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(CurrencyFormatter.format(inv.amount), style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: accent)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => onMarkPaid(inv),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: const Text('Tandai Lunas & Simpan Bukti', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              )),
        ],
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(onPressed: onDismiss, child: const Text('Tutup', style: TextStyle(fontSize: 11))),
        ),
      ],
    );
  }
}
