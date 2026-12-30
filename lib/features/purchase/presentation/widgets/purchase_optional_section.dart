import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/proof_photo_picker.dart';

class PurchaseOptionalSection extends StatelessWidget {
  final TextEditingController invoiceController;
  final TextEditingController notesController;
  final String? proofImagePath;
  final bool isOnline;
  final ValueChanged<String?> onImagePicked;

  const PurchaseOptionalSection({
    super.key,
    required this.invoiceController,
    required this.notesController,
    required this.proofImagePath,
    required this.isOnline,
    required this.onImagePicked,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    return Container(
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 10),
          childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
          visualDensity: VisualDensity.compact,
          dense: true,
          leading: Icon(Icons.tune_rounded, size: 16, color: context.textSub),
          title: Text('Opsi Tambahan (Faktur, Catatan, Foto)', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: context.textMain)),
          children: [
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: invoiceController,
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                    decoration: const InputDecoration(labelText: 'No. Faktur', hintText: 'Otomatis', isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 7)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: notesController,
                    style: const TextStyle(fontSize: 11.5),
                    decoration: const InputDecoration(labelText: 'Catatan', hintText: 'Opsional', isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 7)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ProofPhotoPicker(imagePath: proofImagePath, label: isOnline ? 'Foto Nota Marketplace' : 'Foto Nota Fisik', hint: 'Kamera / Galeri (opsional)', onImagePicked: onImagePicked),
          ],
        ),
      ),
    );
  }
}
