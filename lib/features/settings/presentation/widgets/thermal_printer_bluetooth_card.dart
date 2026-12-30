import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/settings/data/services/bluetooth_printer_service.dart';

class ThermalPrinterBluetoothCard extends StatefulWidget {
  const ThermalPrinterBluetoothCard({super.key});

  @override
  State<ThermalPrinterBluetoothCard> createState() => _ThermalPrinterBluetoothCardState();
}

class _ThermalPrinterBluetoothCardState extends State<ThermalPrinterBluetoothCard> {
  PairedBluetoothPrinter? _saved;
  BluetoothPrinterStatus? _status;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final saved = await BluetoothPrinterService.getSavedPrinter();
    final status = await BluetoothPrinterService.getStatus();
    if (!mounted) return;
    setState(() {
      _saved = saved;
      _status = status;
      _loading = false;
    });
  }

  Future<void> _openPicker() async {
    var status = await BluetoothPrinterService.getStatus();
    if (!status.supported) {
      if (mounted) AppToast.showError(context, 'Perangkat tidak mendukung Bluetooth');
      return;
    }
    if (!status.hasPermission) {
      final granted = await BluetoothPrinterService.requestPermission();
      if (!granted) {
        if (mounted) AppToast.showWarning(context, 'Izinkan akses Bluetooth untuk memilih printer');
        return;
      }
      status = await BluetoothPrinterService.getStatus();
    }
    if (!status.enabled) {
      if (mounted) AppToast.showWarning(context, 'Nyalakan Bluetooth HP terlebih dahulu');
      return;
    }
    final devices = await BluetoothPrinterService.getPairedDevices();
    if (!mounted) return;

    final picked = await showModalBottomSheet<PairedBluetoothPrinter>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
        return SafeArea(
          top: false,
          child: Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.6),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            decoration: BoxDecoration(color: ctx.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: Text('Pilih Printer Bluetooth', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ctx.textMain))),
                    IconButton(onPressed: () => Navigator.pop(ctx), icon: Icon(Icons.close_rounded, color: ctx.textSub, size: 20)),
                  ],
                ),
                if (devices.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Column(
                      children: [
                        Icon(Icons.bluetooth_searching_rounded, size: 36, color: ctx.textSub),
                        const SizedBox(height: 8),
                        Text('Belum ada printer ter-pairing', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ctx.textMain)),
                        const SizedBox(height: 3),
                        Text('Pastikan printer menyala dan sudah dipasangkan di Bluetooth HP.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11.5, color: ctx.textSub)),
                      ],
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: devices.length,
                      separatorBuilder: (_, _) => Divider(height: 1, color: border),
                      itemBuilder: (_, idx) {
                        final d = devices[idx];
                        final active = _saved?.address == d.address;
                        return ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          leading: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(10)),
                            child: Icon(Icons.print_rounded, size: 18, color: isDark ? const Color(0xFF2DD4BF) : AppColors.primary),
                          ),
                          title: Text(d.name, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: ctx.textMain)),
                          subtitle: Text(d.address, style: TextStyle(fontSize: 10.5, fontFamily: 'monospace', color: ctx.textSub)),
                          trailing: active ? Icon(Icons.check_circle_rounded, color: isDark ? const Color(0xFF4ADE80) : AppColors.success, size: 19) : null,
                          onTap: () => Navigator.pop(ctx, d),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
    if (picked != null) {
      await BluetoothPrinterService.saveDefaultPrinter(picked);
      if (!mounted) return;
      setState(() => _saved = picked);
      AppToast.showSuccess(context, 'Printer default: ${picked.name}');
    }
  }

  Future<void> _forgetPrinter() async {
    await BluetoothPrinterService.clearDefaultPrinter();
    if (!mounted) return;
    setState(() => _saved = null);
    AppToast.showSuccess(context, 'Printer default dihapus');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final connected = _saved != null;
    final statusText = _loading
        ? 'Memeriksa Bluetooth...'
        : (connected
            ? '${_saved!.name} (${_saved!.address})'
            : (_status?.enabled == false ? 'Bluetooth HP sedang nonaktif' : 'Belum ada printer dipilih'));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.subtleBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: connected ? accent.withValues(alpha: 0.45) : border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: (connected ? const Color(0xFF059669) : const Color(0xFF0284C7)).withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(10)),
                child: Icon(Icons.bluetooth_rounded, size: 18, color: connected ? (isDark ? const Color(0xFF4ADE80) : const Color(0xFF059669)) : (isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7))),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Printer Bluetooth (In-App)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textMain)),
                    Text(statusText, style: TextStyle(fontSize: 10.5, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              if (connected)
                IconButton(
                  tooltip: 'Hapus printer default',
                  onPressed: _forgetPrinter,
                  icon: Icon(Icons.link_off_rounded, size: 18, color: context.textSub),
                ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openPicker,
              icon: Icon(connected ? Icons.swap_horiz_rounded : Icons.bluetooth_searching_rounded, size: 16, color: accent),
              label: Text(connected ? 'Ganti Printer Bluetooth' : 'Pilih Printer Bluetooth', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: accent)),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: accent.withValues(alpha: 0.45)),
                padding: const EdgeInsets.symmetric(vertical: 9),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
