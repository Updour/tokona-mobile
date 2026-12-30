import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/settings/presentation/widgets/thermal_printer_bluetooth_card.dart';

class ThermalPrinterPaperTab extends StatelessWidget {
  final int paperWidth;
  final int columnWidth;
  final int feedLines;
  final bool autoPrint;
  final bool autoCut;
  final void Function(int paperWidth, int columnWidth) onPaperSizeSelected;
  final ValueChanged<int> onColumnWidthChanged;
  final ValueChanged<int> onFeedLinesChanged;
  final ValueChanged<bool> onAutoPrintChanged;
  final ValueChanged<bool> onAutoCutChanged;

  const ThermalPrinterPaperTab({
    super.key,
    required this.paperWidth,
    required this.columnWidth,
    required this.feedLines,
    required this.autoPrint,
    required this.autoCut,
    required this.onPaperSizeSelected,
    required this.onColumnWidthChanged,
    required this.onFeedLinesChanged,
    required this.onAutoPrintChanged,
    required this.onAutoCutChanged,
  });

  Widget _buildPaperSizeOption(
    BuildContext context, {
    required String title,
    required String subtitle,
    required int value,
    required bool recommended,
    required VoidCallback onSelect,
  }) {
    final isDark = context.isDark;
    final isSelected = paperWidth == value;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    return InkWell(
      onTap: onSelect,
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary.withValues(alpha: isDark ? 0.20 : 0.08) : context.subtleBg,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: isSelected ? accent : border, width: isSelected ? 1.5 : 0.9),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: isSelected ? accent : context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                if (isSelected) Icon(Icons.check_circle_rounded, color: accent, size: 16),
              ],
            ),
            const SizedBox(height: 2),
            Text(subtitle, style: TextStyle(fontSize: 10, color: context.textSub)),
            if (recommended) ...[
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(color: AppColors.success.withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(5)),
                child: Text('Umum', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: isDark ? const Color(0xFF4ADE80) : AppColors.success)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;

    return ListView(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 24),
      children: [
        const ThermalPrinterBluetoothCard(),
        const SizedBox(height: 14),
        Text('UKURAN KERTAS', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 10.5, color: context.textSub, letterSpacing: 0.6)),
        const SizedBox(height: 7),
        Row(
          children: [
            Expanded(child: _buildPaperSizeOption(context, title: '58 mm', subtitle: '384 dots • 32 Kolom', value: 58, recommended: true, onSelect: () => onPaperSizeSelected(58, 32))),
            const SizedBox(width: 8),
            Expanded(child: _buildPaperSizeOption(context, title: '80 mm', subtitle: '576 dots • 48 Kolom', value: 80, recommended: false, onSelect: () => onPaperSizeSelected(80, 48))),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(13), border: Border.all(color: border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Karakter per Baris', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain)),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(6)),
                    child: Text('$columnWidth Kolom', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: accent)),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text('Gunakan 32 kolom untuk kertas 58mm agar teks rapi.', style: TextStyle(fontSize: 10.5, color: context.textSub)),
              Slider(value: columnWidth.toDouble(), min: 28, max: 48, divisions: 20, activeColor: AppColors.primary, label: '$columnWidth kolom', onChanged: (val) => onColumnWidthChanged(val.toInt())),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(13), border: Border.all(color: border)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Jarak Sobek (Feed Lines)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain)),
                  Text('$feedLines Baris', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent)),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [1, 2, 3, 4, 5].map((lines) {
                  final isSelected = feedLines == lines;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.5),
                      child: InkWell(
                        onTap: () => onFeedLinesChanged(lines),
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          decoration: BoxDecoration(
                            color: isSelected ? AppColors.primary : context.surfaceColor,
                            borderRadius: BorderRadius.circular(9),
                            border: Border.all(color: isSelected ? AppColors.primary : border),
                          ),
                          child: Center(child: Text('$lines', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: isSelected ? Colors.white : context.textMain))),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          value: autoPrint,
          title: Text('Cetak Otomatis Saat Lunas', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain)),
          subtitle: Text('Langsung cetak ke printer default saat transaksi selesai', style: TextStyle(fontSize: 10.5, color: context.textSub)),
          activeThumbColor: Colors.white,
          activeTrackColor: AppColors.primary,
          onChanged: onAutoPrintChanged,
        ),
        SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          value: autoCut,
          title: Text('Auto-Cut Kertas', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain)),
          subtitle: Text('Khusus printer yang punya pemotong otomatis', style: TextStyle(fontSize: 10.5, color: context.textSub)),
          activeThumbColor: Colors.white,
          activeTrackColor: AppColors.primary,
          onChanged: onAutoCutChanged,
        ),
      ],
    );
  }
}
