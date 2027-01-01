import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/customer/domain/models/customer_model.dart';
import 'package:tokona/features/customer/presentation/widgets/customer_picker_sheet.dart';

class PosCartCustomerBar extends StatelessWidget {
  final TextEditingController controller;
  final CustomerModel? selectedCustomer;
  final ValueChanged<CustomerModel?> onCustomerChanged;

  const PosCartCustomerBar({
    super.key,
    required this.controller,
    required this.selectedCustomer,
    required this.onCustomerChanged,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhone = selectedCustomer != null && selectedCustomer!.phone != null && selectedCustomer!.phone!.trim().isNotEmpty;
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primaryDark;

    return Container(
      constraints: const BoxConstraints(minHeight: 38),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selectedCustomer != null ? accent.withValues(alpha: 0.5) : (isDark ? Colors.white12 : AppColors.border),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 6),
          Icon(
            selectedCustomer != null ? Icons.person_rounded : Icons.person_outline_rounded,
            size: 16,
            color: selectedCustomer != null ? accent : context.textSub,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Theme(
                  data: Theme.of(context).copyWith(
                    inputDecorationTheme: const InputDecorationTheme(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      isDense: true,
                    ),
                  ),
                  child: TextField(
                    controller: controller,
                    onChanged: (val) {
                      if (selectedCustomer != null && val != selectedCustomer!.name) {
                        onCustomerChanged(null);
                      }
                    },
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.textMain),
                    decoration: InputDecoration.collapsed(
                      hintText: 'Nama pelanggan (opsional / kasbon)',
                      hintStyle: TextStyle(fontSize: 11.5, color: context.textSub),
                    ),
                  ),
                ),
                if (hasPhone)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Row(
                      children: [
                        Icon(Icons.phone_outlined, size: 11, color: context.textSub),
                        const SizedBox(width: 3),
                        Text(
                          selectedCustomer!.phone!.trim(),
                          style: TextStyle(fontSize: 10, color: context.textSub, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (selectedCustomer != null)
            GestureDetector(
              onTap: () {
                controller.clear();
                onCustomerChanged(null);
              },
              child: Container(
                padding: const EdgeInsets.all(4),
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(color: isDark ? Colors.white12 : AppColors.border, shape: BoxShape.circle),
                child: Icon(Icons.close_rounded, size: 12, color: context.textSub),
              ),
            ),
          InkWell(
            onTap: () {
              HapticFeedback.lightImpact();
              CustomerPickerSheet.show(
                context,
                selectedCustomer: selectedCustomer,
                onCustomerSelected: (c) {
                  controller.text = c?.name ?? '';
                  onCustomerChanged(c);
                },
              );
            },
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.contacts_rounded, size: 13, color: accent),
                  const SizedBox(width: 4),
                  Text('Pilih', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

