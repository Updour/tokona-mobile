import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/settings/data/services/bluetooth_printer_service.dart';

class ThermalPrinterTestDialog extends StatefulWidget {
  final int paperWidth;
  final int columnWidth;
  final int feedLines;
  final bool autoCut;
  final String sampleText;

  const ThermalPrinterTestDialog({
    super.key,
    required this.paperWidth,
    required this.columnWidth,
    required this.feedLines,
    required this.autoCut,
    required this.sampleText,
  });

  static Future<void> show(
    BuildContext context, {
    required int paperWidth,
    required int columnWidth,
    required int feedLines,
    required bool autoCut,
    required String sampleText,
  }) =>
      showDialog(
        context: context,
        builder: (_) => ThermalPrinterTestDialog(
          paperWidth: paperWidth,
          columnWidth: columnWidth,
          feedLines: feedLines,
          autoCut: autoCut,
          sampleText: sampleText,
        ),
      );

  @override
  State<ThermalPrinterTestDialog> createState() => _ThermalPrinterTestDialogState();
}

class _ThermalPrinterTestDialogState extends State<ThermalPrinterTestDialog> {
  PairedBluetoothPrinter? _printer;
  bool _printing = false;

  @override
  void initState() {
    super.initState();
    BluetoothPrinterService.getSavedPrinter().then((p) {
      if (mounted) setState(() => _printer = p);
    });
  }

  Future<void> _printReal() async {
    final printer = _printer;
    if (printer == null) {
      AppToast.showWarning(context, 'Pilih Printer Bluetooth dulu di tab Kertas & Driver');
      return;
    }
    setState(() => _printing = true);
    final res = await BluetoothPrinterService.printEscPos(
      address: printer.address,
      text: widget.sampleText,
      feedLines: widget.feedLines,
      autoCut: widget.autoCut,
    );
    if (!mounted) return;
    setState(() => _printing = false);
    if (res.ok) {
      Navigator.pop(context);
      AppToast.showSuccess(context, res.message);
    } else {
      AppToast.showError(context, res.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final dots = widget.paperWidth >= 80 ? 576 : 384;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;

    return AlertDialog(
      backgroundColor: context.surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(
        children: [
          Icon(Icons.print_rounded, color: accent, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Text('Uji Cetak ${widget.paperWidth}mm', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: context.textMain)),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _printer != null
                ? 'Target printer: ${_printer!.name}'
                : 'Belum ada printer Bluetooth yang dipilih. Pilih dulu di tab Kertas & Driver.',
            style: TextStyle(fontSize: 12, color: context.textSub),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(10), border: Border.all(color: border)),
            child: Text(
              '• Lebar Kertas : ${widget.paperWidth}mm ($dots dots)\n'
              '• Karakter/Line: ${widget.columnWidth} Kolom\n'
              '• Feed Akhir   : ${widget.feedLines} baris kosong\n'
              '• Auto Cut     : ${widget.autoCut ? "Aktif" : "Nonaktif"}',
              style: TextStyle(fontSize: 11.5, fontFamily: 'monospace', height: 1.45, color: context.textMain),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _printing
              ? null
              : () {
                  Clipboard.setData(ClipboardData(text: widget.sampleText));
                  Navigator.pop(context);
                  AppToast.showSuccess(context, 'Teks struk sampel disalin');
                },
          child: const Text('Salin Teks'),
        ),
        ElevatedButton.icon(
          onPressed: _printing ? null : _printReal,
          icon: _printing
              ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.print_rounded, size: 16),
          label: Text(_printing ? 'Mencetak...' : 'Cetak Sekarang'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
      ],
    );
  }
}
