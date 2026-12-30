import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/pos/domain/models/sale_model.dart';
import 'package:tokona/features/pos/presentation/controllers/sale_history_controller.dart';
import 'package:tokona/features/pos/presentation/widgets/shift_drawer_card.dart';
import 'package:tokona/features/settings/data/services/bluetooth_printer_service.dart';
import 'package:tokona/features/settings/presentation/controllers/app_preferences_controller.dart';
import 'package:url_launcher/url_launcher.dart';

class ShiftRecapSheet extends ConsumerStatefulWidget {
  const ShiftRecapSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const ShiftRecapSheet(),
      );

  @override
  ConsumerState<ShiftRecapSheet> createState() => _ShiftRecapSheetState();
}

class _ShiftRecapSheetState extends ConsumerState<ShiftRecapSheet> {
  bool _printing = false;
  double _openingCash = 0.0;
  double? _countedCash;

  String _dayKey(String prefix, String storeId) {
    final now = DateTime.now();
    return '${prefix}_${storeId}_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final storeId = ref.read(authProvider).currentStore?.id;
      if (storeId == null) return;
      ref.read(saleHistoryControllerProvider.notifier).loadSales(storeId);
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _openingCash = prefs.getDouble(_dayKey('shift_opening', storeId)) ?? 0.0;
        _countedCash = prefs.getDouble(_dayKey('shift_counted', storeId));
      });
    });
  }

  Future<void> _saveOpening(double val) async {
    setState(() => _openingCash = val);
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId != null) await (await SharedPreferences.getInstance()).setDouble(_dayKey('shift_opening', storeId), val);
  }

  Future<void> _saveCounted(double? val) async {
    setState(() => _countedCash = val);
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    final prefs = await SharedPreferences.getInstance();
    val == null ? await prefs.remove(_dayKey('shift_counted', storeId)) : await prefs.setDouble(_dayKey('shift_counted', storeId), val);
  }

  String _buildRecapText({
    required String storeName, required String cashier, required int validCount, required int voidCount, required int pendingCount,
    required double totalOmset, required double totalProfit, required double cashTotal, required double transferTotal, required double qrisTotal, required double kasbonTotal,
  }) {
    final sep = '--------------------------------';
    return [
      storeName.toUpperCase(), 'REKAP TUTUP KASIR', DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now()), 'Kasir: $cashier', sep,
      'Nota Valid   : $validCount', 'Menunggu TF  : $pendingCount', 'Nota Batal   : $voidCount', sep,
      'Tunai        : ${CurrencyFormatter.format(cashTotal)}', 'Transfer     : ${CurrencyFormatter.format(transferTotal)}',
      'QRIS         : ${CurrencyFormatter.format(qrisTotal)}', 'Kasbon Baru  : ${CurrencyFormatter.format(kasbonTotal)}', sep,
      'TOTAL OMSET  : ${CurrencyFormatter.format(totalOmset)}', 'LABA KOTOR   : ${CurrencyFormatter.format(totalProfit)}', sep,
      'Modal Awal   : ${CurrencyFormatter.format(_openingCash)}', 'Seharusnya   : ${CurrencyFormatter.format(_openingCash + cashTotal)}',
      if (_countedCash != null) ...['Uang Fisik   : ${CurrencyFormatter.format(_countedCash!)}', 'Selisih      : ${CurrencyFormatter.format(_countedCash! - (_openingCash + cashTotal))}'],
      sep,
    ].join('\n');
  }

  Future<void> _printRecap(String text) async {
    final printer = await BluetoothPrinterService.getSavedPrinter();
    if (!mounted) return;
    if (printer == null) {
      Clipboard.setData(ClipboardData(text: text));
      AppToast.showWarning(context, 'Printer belum dipilih • teks rekap disalin');
      return;
    }
    setState(() => _printing = true);
    final prefs = ref.read(appPreferencesProvider);
    final res = await BluetoothPrinterService.printEscPos(
      address: printer.address,
      text: text,
      feedLines: prefs.printerFeedLines,
      autoCut: prefs.printerAutoCut,
    );
    if (!mounted) return;
    setState(() => _printing = false);
    if (res.ok) {
      AppToast.showSuccess(context, 'Rekap dicetak ke ${printer.name}');
    } else {
      AppToast.showError(context, res.message);
    }
  }

  Future<void> _sendWa(String text) async {
    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) AppToast.showSuccess(context, 'Rekap disalin ke clipboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final auth = ref.watch(authProvider);
    final state = ref.watch(saleHistoryControllerProvider);
    final now = DateTime.now();

    final todayAll = state.sales.where((s) => s.createdAt.year == now.year && s.createdAt.month == now.month && s.createdAt.day == now.day).toList();
    final voided = todayAll.where((s) => s.isVoided).toList();
    final pending = todayAll.where((s) => !s.isVoided && s.status.toUpperCase() == 'PENDING_TRANSFER').toList();
    final valid = todayAll.where((s) => !s.isVoided && s.status.toUpperCase() != 'PENDING_TRANSFER').toList();

    double sumBy(bool Function(SaleModel s) test) => valid.where(test).fold<double>(0.0, (a, s) => a + s.finalAmount);
    final cashTotal = sumBy((s) => s.paymentMethod.toUpperCase().contains('TUNAI') || s.paymentMethod.toUpperCase() == 'CASH');
    final qrisTotal = sumBy((s) => s.paymentMethod.toUpperCase().contains('QRIS'));
    final kasbonTotal = sumBy((s) => s.paymentMethod.toUpperCase() == 'KASBON');
    final transferTotal = (valid.fold<double>(0.0, (a, s) => a + s.finalAmount) - cashTotal - qrisTotal - kasbonTotal).clamp(0.0, double.infinity);
    final totalOmset = valid.fold<double>(0.0, (a, s) => a + s.finalAmount);
    final totalProfit = valid.fold<double>(0.0, (a, s) => a + s.totalProfit);

    final recapText = _buildRecapText(
      storeName: auth.currentStore?.name ?? 'Tokona Store',
      cashier: auth.currentUser?.fullName ?? 'Kasir',
      validCount: valid.length,
      voidCount: voided.length,
      pendingCount: pending.length,
      totalOmset: totalOmset,
      totalProfit: totalProfit,
      cashTotal: cashTotal,
      transferTotal: transferTotal,
      qrisTotal: qrisTotal,
      kasbonTotal: kasbonTotal,
    );

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 12),
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(11)),
                    child: Icon(Icons.summarize_outlined, color: accent, size: 19),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Rekap Tutup Kasir', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
                      Text(DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(now), style: TextStyle(fontSize: 11, color: context.textSub)),
                    ]),
                  ),
                  IconButton(onPressed: () => Navigator.of(context).pop(), icon: Icon(Icons.close_rounded, color: context.textSub, size: 20)),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.18 : 0.08), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.primary.withValues(alpha: 0.28))),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Omset Bersih Hari Ini', style: TextStyle(fontSize: 11, color: accent, fontWeight: FontWeight.w700)),
                      Text(CurrencyFormatter.format(totalOmset), style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: isDark ? Colors.white : AppColors.primaryDark)),
                    ]),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('Laba Kotor', style: TextStyle(fontSize: 10.5, color: context.textSub)),
                      Text(CurrencyFormatter.format(totalProfit), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: isDark ? const Color(0xFF4ADE80) : AppColors.success)),
                    ]),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              ShiftDrawerCard(
                openingCash: _openingCash,
                cashSales: cashTotal,
                countedCash: _countedCash,
                onOpeningChanged: _saveOpening,
                onCountedChanged: _saveCounted,
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: border)),
                child: Column(
                  children: [
                    _row(context, 'Tunai Laci', CurrencyFormatter.format(cashTotal)),
                    Divider(height: 14, color: border),
                    _row(context, 'Transfer Bank', CurrencyFormatter.format(transferTotal)),
                    Divider(height: 14, color: border),
                    _row(context, 'QRIS', CurrencyFormatter.format(qrisTotal)),
                    Divider(height: 14, color: border),
                    _row(context, 'Kasbon Baru', CurrencyFormatter.format(kasbonTotal)),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: _badgeBox(context, 'Valid', '${valid.length} nota', AppColors.success, border)),
                  const SizedBox(width: 8),
                  Expanded(child: _badgeBox(context, 'Menunggu TF', '${pending.length} nota', const Color(0xFFD97706), border)),
                  const SizedBox(width: 8),
                  Expanded(child: _badgeBox(context, 'Batal', '${voided.length} nota', AppColors.error, border)),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _printing ? null : () => _printRecap(recapText),
                      icon: _printing
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.print_outlined, size: 17),
                      label: Text(_printing ? 'Mencetak...' : 'Cetak'),
                      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), side: BorderSide(color: border), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _sendWa(recapText),
                      icon: const Icon(Icons.send_rounded, size: 16),
                      label: const Text('Kirim WA', style: TextStyle(fontWeight: FontWeight.w800)),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF16A34A), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: context.textSub)),
          Text(value, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: context.textMain)),
        ],
      );

  Widget _badgeBox(BuildContext context, String label, String value, Color color, Color border) => Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(color: color.withValues(alpha: context.isDark ? 0.16 : 0.08), borderRadius: BorderRadius.circular(11), border: Border.all(color: color.withValues(alpha: 0.25))),
        child: Column(
          children: [
            Text(label, style: TextStyle(fontSize: 9.5, color: context.textSub, fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 1),
            Text(value, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: context.isDark ? Color.lerp(color, Colors.white, 0.24)! : color)),
          ],
        ),
      );
}
