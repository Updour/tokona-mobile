import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';

class ShipmentCaptchaPrompt extends StatelessWidget {
  final String courierName;
  final Uint8List? imageBytes;
  final bool isLoadingImage;
  final String? errorMessage;
  final TextEditingController controller;
  final VoidCallback onRefreshCaptcha;
  final VoidCallback onSubmit;

  const ShipmentCaptchaPrompt({
    super.key,
    required this.courierName,
    required this.imageBytes,
    required this.isLoadingImage,
    required this.controller,
    required this.onRefreshCaptcha,
    required this.onSubmit,
    this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final cardBg = isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC);
    final borderColor = isDark ? const Color(0xFF334155) : AppColors.border;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.verified_user_outlined, size: 38, color: AppColors.primary),
            const SizedBox(height: 10),
            Text(
              'Verifikasi Captcha $courierName',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'Ketik kode yang terlihat pada gambar di bawah untuk melacak paket.',
              style: TextStyle(fontSize: 12, color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            if (errorMessage != null && errorMessage!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                errorMessage!,
                style: const TextStyle(fontSize: 11.5, color: Color(0xFFDC2626), fontWeight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 180,
                  height: 56,
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: borderColor),
                  ),
                  alignment: Alignment.center,
                  child: isLoadingImage
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.2, color: AppColors.primary),
                        )
                      : (imageBytes != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(9),
                              child: Image.memory(
                                imageBytes!,
                                width: 178,
                                height: 54,
                                fit: BoxFit.contain,
                              ),
                            )
                          : Text(
                              'Gagal memuat',
                              style: TextStyle(fontSize: 11.5, color: isDark ? const Color(0xFF94A3B8) : AppColors.textMuted),
                            )),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  onPressed: isLoadingImage ? null : onRefreshCaptcha,
                  icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
                  tooltip: 'Ganti Captcha',
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: 220,
              child: TextField(
                controller: controller,
                textAlign: TextAlign.center,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                enableSuggestions: false,
                maxLength: 5,
                onChanged: (val) {
                  if (val.trim().length == 5) {
                    FocusScope.of(context).unfocus();
                    onSubmit();
                  }
                },
                onSubmitted: (_) => onSubmit(),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                  color: textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Ketik 5 kode di atas',
                  hintStyle: const TextStyle(letterSpacing: 0, fontWeight: FontWeight.w400),
                  counterText: '',
                  isDense: true,
                  filled: true,
                  fillColor: cardBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: borderColor),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: onSubmit,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text('Lacak Paket', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }
}
