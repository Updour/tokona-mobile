import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/pos/data/services/bank_transfer_notification_service.dart';
import 'package:tokona/features/pos/presentation/controllers/sale_history_controller.dart';
import 'package:tokona/features/purchase/data/services/shopee_notification_service.dart';

class AutoLunasQcSheet extends ConsumerStatefulWidget {
  const AutoLunasQcSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const AutoLunasQcSheet(),
      );

  @override
  ConsumerState<AutoLunasQcSheet> createState() => _AutoLunasQcSheetState();
}

class _AutoLunasQcSheetState extends ConsumerState<AutoLunasQcSheet> {
  final _pkgCtrl = TextEditingController(text: 'com.seabank.android');
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  bool _listenerEnabled = false;
  String? _simResult;
  bool _simOk = false;

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  @override
  void dispose() {
    _pkgCtrl.dispose();
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _checkPermission() async {
    final enabled = await ref.read(shopeeNotificationServiceProvider).isListenerEnabled();
    if (mounted) setState(() => _listenerEnabled = enabled);
  }

  void _applyPreset(String pkg, String title, String body) {
    _pkgCtrl.text = pkg;
    _titleCtrl.text = title;
    _bodyCtrl.text = body;
    _runSimulation();
  }

  void _runSimulation() {
    final match = BankTransferNotificationService.parseBankNotification(
      packageName: _pkgCtrl.text.trim(),
      title: _titleCtrl.text.trim(),
      body: _bodyCtrl.text.trim(),
    );
    if (match == null) {
      setState(() {
        _simOk = false;
        _simResult = 'Tidak terbaca sebagai transfer masuk (cek kata kunci / nominal Rp).';
      });
      return;
    }
    final sales = ref.read(saleHistoryControllerProvider).sales;
    final sale = BankTransferNotificationService.findMatchingPendingSale(sales, match.amount);
    setState(() {
      _simOk = sale != null;
      _simResult = sale != null
          ? 'COCOK: ${match.bankName} ${CurrencyFormatter.format(match.amount)} → Nota ${sale.invoiceNumber}'
          : 'Terbaca ${match.bankName} ${CurrencyFormatter.format(match.amount)}, tapi belum ada nota pending nominal sama.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final logs = BankTransferNotificationService.recentLogs;
    final mq = MediaQuery.of(context);
    final bottomInset = mq.viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(maxHeight: (mq.size.height - bottomInset) * 0.92),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('QC Auto-Lunas Bank', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
                  Text('Cek izin, simulasi teks notif, & log asli HP', style: TextStyle(fontSize: 11, color: context.textSub)),
                ])),
                IconButton(icon: Icon(Icons.refresh_rounded, color: accent), onPressed: _checkPermission),
                IconButton(icon: Icon(Icons.close_rounded, color: context.textSub), onPressed: () => Navigator.of(context).pop()),
              ]),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: (_listenerEnabled ? const Color(0xFF10B981) : const Color(0xFFF59E0B)).withValues(alpha: isDark ? 0.18 : 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: (_listenerEnabled ? const Color(0xFF10B981) : const Color(0xFFF59E0B)).withValues(alpha: 0.4)),
                ),
                child: Row(children: [
                  Icon(_listenerEnabled ? Icons.verified_rounded : Icons.warning_amber_rounded, size: 18, color: _listenerEnabled ? const Color(0xFF10B981) : const Color(0xFFF59E0B)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_listenerEnabled ? 'Akses notifikasi AKTIF' : 'Akses notifikasi BELUM aktif', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: context.textMain))),
                  TextButton(
                    onPressed: () async {
                      await ref.read(shopeeNotificationServiceProvider).openSettings();
                      await Future.delayed(const Duration(milliseconds: 500));
                      _checkPermission();
                    },
                    child: const Text('Buka Izin', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5)),
                  ),
                ]),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  children: [
                    Text('Tes Simulasi (Aman, tidak mengubah data)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: context.textMain)),
                    const SizedBox(height: 6),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      _presetChip('SeaBank', () => _applyPreset('com.seabank.android', 'Transfer Masuk', 'Kamu menerima transfer saldo senilai Rp574.000 dari AB...')),
                      _presetChip('BCA', () => _applyPreset('com.bca', 'm-Transfer', 'Transfer masuk Rp 50.000 dari BUDI')),
                      _presetChip('BRImo', () => _applyPreset('id.co.bri.brimo', 'BRImo', 'Dana masuk Rp 50.000 ke rekening Anda')),
                      _presetChip('QRIS', () => _applyPreset('id.dana', 'QRIS', 'Pembayaran QRIS berhasil diterima Rp 50.000')),
                    ]),
                    const SizedBox(height: 8),
                    TextField(controller: _titleCtrl, decoration: _deco('Judul Notifikasi', border)),
                    const SizedBox(height: 6),
                    TextField(controller: _bodyCtrl, maxLines: 2, decoration: _deco('Isi Notifikasi (contoh: Transfer masuk Rp 50.000)', border)),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: _runSimulation,
                      icon: const Icon(Icons.play_arrow_rounded, size: 18),
                      label: const Text('Uji Pembacaan Notifikasi', style: TextStyle(fontWeight: FontWeight.w700)),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11))),
                    ),
                    if (_simResult != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: (_simOk ? const Color(0xFF10B981) : const Color(0xFFF59E0B)).withValues(alpha: isDark ? 0.2 : 0.12), borderRadius: BorderRadius.circular(10)),
                        child: Text(_simResult!, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: context.textMain)),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(children: [
                      Expanded(child: Text('Log Notifikasi Asli HP (${logs.length})', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: context.textMain))),
                      if (logs.isNotEmpty) ...[
                        TextButton(
                          onPressed: () {
                            final buf = logs.map((l) => '[${DateFormat('HH:mm:ss').format(l.capturedAt)}] ${l.packageName} | ${l.title} | ${l.body} => ${l.result}').join('\n');
                            Clipboard.setData(ClipboardData(text: buf));
                            AppToast.showSuccess(context, 'Semua log QC disalin');
                          },
                          child: const Text('Salin Log', style: TextStyle(fontSize: 11)),
                        ),
                        TextButton(onPressed: () { BankTransferNotificationService.recentLogs.clear(); setState(() {}); }, child: const Text('Hapus', style: TextStyle(fontSize: 11))),
                      ],
                    ]),
                    if (logs.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12)),
                        child: Text('Belum ada notifikasi bank/e-wallet yang masuk sejak aplikasi dibuka.', style: TextStyle(fontSize: 11.5, color: context.textSub)),
                      )
                    else
                      ...logs.map((l) => Container(
                            margin: const EdgeInsets.only(bottom: 7),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(11), border: Border.all(color: border)),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                                Flexible(child: Text(l.packageName, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: accent), overflow: TextOverflow.ellipsis)),
                                Text(DateFormat('HH:mm:ss').format(l.capturedAt), style: TextStyle(fontSize: 10, color: context.textSub)),
                              ]),
                              const SizedBox(height: 2),
                              Text('${l.title} — ${l.body}', style: TextStyle(fontSize: 11, color: context.textMain), maxLines: 2, overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 3),
                              Text(l.result, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: l.matched ? const Color(0xFF10B981) : const Color(0xFFF59E0B))),
                            ]),
                          )),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _presetChip(String label, VoidCallback onTap) => ActionChip(label: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)), onPressed: onTap);

  InputDecoration _deco(String label, Color border) => InputDecoration(
        labelText: label,
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: border)),
      );
}
