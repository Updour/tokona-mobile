import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/customer/domain/models/customer_model.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';

class AiCopilotMentionPanel extends StatelessWidget {
  final String mode; // '@' | '#'
  final List<ProductModel> products;
  final List<CustomerModel> customers;
  final ValueChanged<ProductModel> onPickProduct;
  final ValueChanged<CustomerModel> onPickCustomer;
  final VoidCallback onClose;

  const AiCopilotMentionPanel({
    super.key,
    required this.mode,
    required this.products,
    required this.customers,
    required this.onPickProduct,
    required this.onPickCustomer,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final isProduct = mode == '@';
    final accent = isProduct ? (isDark ? const Color(0xFF2DD4BF) : AppColors.primary) : const Color(0xFFA78BFA);
    final isEmpty = isProduct ? products.isEmpty : customers.isEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      constraints: const BoxConstraints(maxHeight: 190),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.10), blurRadius: 12, offset: const Offset(0, -2))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 7, 8, 5),
            child: Row(
              children: [
                Text(
                  isProduct ? 'PILIH PRODUK (@)' : 'PILIH PELANGGAN (#)',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: accent, letterSpacing: 0.5),
                ),
                const Spacer(),
                InkWell(
                  onTap: onClose,
                  child: Icon(Icons.close_rounded, size: 16, color: context.textSub),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: border),
          if (isEmpty)
            Padding(
              padding: const EdgeInsets.all(14),
              child: Text(isProduct ? 'Produk tidak ditemukan.' : 'Pelanggan tidak ditemukan.', style: TextStyle(fontSize: 11.5, color: context.textSub)),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: isProduct ? products.length : customers.length,
                separatorBuilder: (_, _) => Divider(height: 1, color: border),
                itemBuilder: (context, i) {
                  if (isProduct) {
                    final p = products[i];
                    return InkWell(
                      onTap: () => onPickProduct(p),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(p.name, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                                  Text('Stok ${p.stockBase.toStringAsFixed(0)} ${p.baseUnit}', style: TextStyle(fontSize: 10.5, color: context.textSub)),
                                ],
                              ),
                            ),
                            Text(CurrencyFormatter.format(p.baseSellingPrice), style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: accent)),
                          ],
                        ),
                      ),
                    );
                  }
                  final c = customers[i];
                  return InkWell(
                    onTap: () => onPickCustomer(c),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.name, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                                Text(c.phone?.isNotEmpty == true ? c.phone! : c.typeLabel, style: TextStyle(fontSize: 10.5, color: context.textSub)),
                              ],
                            ),
                          ),
                          if (c.hasReceivable)
                            Text('Kasbon ${CurrencyFormatter.format(c.receivableBalance)}', style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: Color(0xFFF59E0B))),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
