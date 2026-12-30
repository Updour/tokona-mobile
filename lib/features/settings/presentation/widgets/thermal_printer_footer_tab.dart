import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';

class ThermalPrinterFooterTab extends StatelessWidget {
  final TextEditingController footerController;
  final TextEditingController policyController;
  final TextEditingController socialController;
  final bool monospaceWhatsApp;
  final ValueChanged<bool> onMonospaceWhatsAppChanged;
  final VoidCallback onChanged;

  const ThermalPrinterFooterTab({
    super.key,
    required this.footerController,
    required this.policyController,
    required this.socialController,
    required this.monospaceWhatsApp,
    required this.onMonospaceWhatsAppChanged,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: context.subtleBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              const Icon(Icons.favorite_rounded, color: Color(0xFFE11D48), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Atur pesan penutup, ucapan terima kasih, dan kebijakan garansi di bagian bawah struk.',
                  style: TextStyle(fontSize: 11, color: context.textSub, height: 1.3),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: footerController,
          decoration: const InputDecoration(
            labelText: 'Pesan Terima Kasih Utama *',
            hintText: 'Terima kasih atas kunjungan Anda!',
            prefixIcon: Icon(Icons.favorite_outline_rounded, size: 20),
          ),
          onChanged: (_) => onChanged(),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: policyController,
          decoration: const InputDecoration(
            labelText: 'Kebijakan Toko / Garansi (Opsional)',
            hintText: 'Barang yang dibeli tidak dapat ditukar',
            prefixIcon: Icon(Icons.verified_user_outlined, size: 20),
          ),
          maxLines: 2,
          onChanged: (_) => onChanged(),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: socialController,
          decoration: const InputDecoration(
            labelText: 'Media Sosial / Website Toko (Opsional)',
            hintText: 'IG: @tokona.id • WA: 0812-xxx',
            prefixIcon: Icon(Icons.language_rounded, size: 20),
          ),
          onChanged: (_) => onChanged(),
        ),
        const SizedBox(height: 14),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: monospaceWhatsApp,
          title: Text('Struk Monospace di WhatsApp', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain)),
          subtitle: Text('Format monospace agar rapi seperti struk thermal asli', style: TextStyle(fontSize: 10.5, color: context.textSub)),
          activeThumbColor: Colors.white,
          activeTrackColor: AppColors.primary,
          onChanged: onMonospaceWhatsAppChanged,
        ),
      ],
    );
  }
}
