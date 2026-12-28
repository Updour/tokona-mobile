import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';

class PosQuickCashPills extends StatelessWidget {
  final double finalAmount;
  final ValueChanged<double> onQuickCashSelected;

  const PosQuickCashPills({
    super.key,
    required this.finalAmount,
    required this.onQuickCashSelected,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp', decimalDigits: 0);
    final double base = finalAmount;
    final List<double> higherPresets = [];

    void addIfHigher(double candidate) {
      if (candidate > base && !higherPresets.contains(candidate)) {
        higherPresets.add(candidate);
      }
    }

    if (base > 0) {
      addIfHigher(((base / 5000).ceil()) * 5000.0);
      addIfHigher(((base / 10000).ceil()) * 10000.0);
      addIfHigher(((base / 20000).ceil()) * 20000.0);
      addIfHigher(((base / 50000).ceil()) * 50000.0);
      addIfHigher(((base / 100000).ceil()) * 100000.0);
      if (higherPresets.length < 3) addIfHigher(100000);
      if (higherPresets.length < 4) addIfHigher(200000);
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildPill(
            label: 'Uang Pas',
            bgColor: const Color(0xFFECFDF5),
            borderColor: const Color(0xFF6EE7B7),
            textColor: const Color(0xFF047857),
            icon: Icons.check_circle_outline_rounded,
            onTap: () => onQuickCashSelected(finalAmount),
          ),
          ...higherPresets.take(4).map((val) => _buildPill(
                label: currency.format(val),
                bgColor: context.surfaceColor,
                borderColor: context.isDark ? Colors.white12 : AppColors.border,
                textColor: context.textMain,
                onTap: () => onQuickCashSelected(val),
              )),
        ],
      ),
    );
  }

  Widget _buildPill({
    required String label,
    required Color bgColor,
    required Color borderColor,
    required Color textColor,
    IconData? icon,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 13.5, color: textColor),
                const SizedBox(width: 4),
              ],
              Text(label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: textColor)),
            ],
          ),
        ),
      ),
    );
  }
}

