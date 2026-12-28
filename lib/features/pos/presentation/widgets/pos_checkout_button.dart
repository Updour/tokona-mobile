import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';

class PosCheckoutButton extends StatelessWidget {
  final bool isProcessing;
  final bool isEmpty;
  final bool isKasbon;
  final VoidCallback onCheckout;

  const PosCheckoutButton({
    super.key,
    required this.isProcessing,
    required this.isEmpty,
    required this.isKasbon,
    required this.onCheckout,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: isProcessing
              ? null
              : (isKasbon
                  ? const LinearGradient(colors: [Color(0xFFD97706), Color(0xFFB45309)])
                  : AppColors.primaryGradient),
          color: isProcessing ? AppColors.border : null,
          borderRadius: BorderRadius.circular(12),
        ),
        child: ElevatedButton(
          onPressed: isProcessing || isEmpty ? null : onCheckout,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: isProcessing
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : Text(
                  isKasbon ? 'Simpan Kasbon' : 'Bayar Sekarang',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
        ),
      ),
    );
  }
}

