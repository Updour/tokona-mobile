import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/payment/domain/models/payment_account_model.dart';
import 'package:tokona/features/payment/presentation/controllers/payment_account_controller.dart';

class AddPaymentAccountDialog extends ConsumerStatefulWidget {
  final PaymentAccountModel? initialAccount;

  const AddPaymentAccountDialog({super.key, this.initialAccount});

  static Future<PaymentAccountModel?> show(
    BuildContext context, {
    PaymentAccountModel? initialAccount,
  }) {
    return showModalBottomSheet<PaymentAccountModel>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddPaymentAccountDialog(initialAccount: initialAccount),
    );
  }

  @override
  ConsumerState<AddPaymentAccountDialog> createState() => _AddPaymentAccountDialogState();
}

class _AddPaymentAccountDialogState extends ConsumerState<AddPaymentAccountDialog> {
  final _nameController = TextEditingController();
  final _numberController = TextEditingController();
  final _holderController = TextEditingController();
  final _initialBalanceController = TextEditingController();
  final _currentBalanceController = TextEditingController();
  String _selectedType = 'bank';
  bool _isSaving = false;

  static const List<(String name, String type)> _presets = [
    ('Bank BCA', 'bank'), ('SeaBank', 'bank'), ('Bank BRI', 'bank'), ('Bank Mandiri', 'bank'), ('Bank BNI', 'bank'),
    ('QRIS Toko', 'qris'), ('DANA', 'ewallet'), ('GoPay', 'ewallet'), ('ShopeePay', 'ewallet'), ('Kas Laci', 'cash'),
  ];

  @override
  void initState() {
    super.initState();
    final acc = widget.initialAccount;
    if (acc != null) {
      _nameController.text = acc.name;
      _numberController.text = acc.accountNumber ?? '';
      _holderController.text = acc.holderName ?? '';
      _initialBalanceController.text = acc.initialBalance > 0 ? CurrencyFormatter.formatNumber(acc.initialBalance) : '';
      _currentBalanceController.text = acc.currentBalance != 0 ? CurrencyFormatter.formatNumber(acc.currentBalance.abs()) : '0';
      _selectedType = acc.type;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _numberController.dispose();
    _holderController.dispose();
    _initialBalanceController.dispose();
    _currentBalanceController.dispose();
    super.dispose();
  }

  void _applyPreset((String name, String type) p) {
    setState(() {
      _nameController.text = p.$1;
      _selectedType = p.$2;
      if (p.$2 == 'cash') {
        _numberController.clear();
        if (_holderController.text.trim().isEmpty) _holderController.text = 'Kasir Toko';
      }
    });
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      AppToast.showWarning(context, 'Nama bank atau e-wallet wajib diisi');
      return;
    }
    final store = ref.read(authProvider).currentStore;
    if (store == null) return;

    setState(() => _isSaving = true);
    final number = _numberController.text.trim();
    final holder = _holderController.text.trim();
    final initialBal = double.tryParse(_initialBalanceController.text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0.0;

    if (widget.initialAccount != null) {
      final currentBal = _currentBalanceController.text.trim().isEmpty ? 0.0 : CurrencyFormatter.parse(_currentBalanceController.text);
      final updated = widget.initialAccount!.copyWith(
        name: name,
        type: _selectedType,
        accountNumber: number.isEmpty ? null : number,
        holderName: holder.isEmpty ? null : holder,
        initialBalance: initialBal,
        currentBalance: currentBal,
      );
      await ref.read(paymentAccountListProvider.notifier).updateAccount(updated);
      if (mounted) Navigator.of(context).pop(updated);
    } else {
      final created = await ref.read(paymentAccountListProvider.notifier).addAccount(
            store.id,
            name: name,
            type: _selectedType,
            accountNumber: number.isEmpty ? null : number,
            holderName: holder.isEmpty ? null : holder,
            initialBalance: initialBal,
          );
      if (mounted) Navigator.of(context).pop(created);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialAccount != null;
    final isDark = context.isDark;
    final borderColor = isDark ? const Color(0xFF334155) : AppColors.border;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.90),
        padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + MediaQuery.of(context).viewInsets.bottom),
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: borderColor, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 14),
              Row(children: [
                Container(width: 40, height: 40, decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.12), borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.account_balance_rounded, color: AppColors.primary, size: 20)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(isEditing ? 'Ubah Akun Pembayaran' : 'Tambah Rekening / E-Wallet', style: AppTypography.headingSmall.copyWith(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('Pilih tipe akun lalu lengkapi detailnya', style: TextStyle(fontSize: 11.5, color: context.textSub)),
                ])),
                IconButton(icon: Icon(Icons.close_rounded, color: context.textSub), onPressed: () => Navigator.of(context).pop()),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                _typeCard('bank', 'Bank', Icons.account_balance_rounded, borderColor),
                const SizedBox(width: 8),
                _typeCard('ewallet', 'E-Wallet', Icons.account_balance_wallet_rounded, borderColor),
                const SizedBox(width: 8),
                _typeCard('qris', 'QRIS', Icons.qr_code_2_rounded, borderColor),
                const SizedBox(width: 8),
                _typeCard('cash', 'Kas', Icons.payments_rounded, borderColor),
              ]),
              const SizedBox(height: 12),
              Text('Pilihan Cepat', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.textSub)),
              const SizedBox(height: 6),
              SizedBox(
                height: 32,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: _presets.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, i) {
                    final p = _presets[i];
                    final selected = _nameController.text.trim().toLowerCase() == p.$1.toLowerCase();
                    return InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _applyPreset(p),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected ? AppColors.primary.withValues(alpha: isDark ? 0.25 : 0.12) : context.subtleBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: selected ? AppColors.primary : borderColor),
                        ),
                        child: Text(p.$1, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: selected ? AppColors.primary : context.textMain)),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              _input(_nameController, 'Nama Akun', 'Contoh: Bank BCA / SeaBank', Icons.badge_outlined, borderColor),
              if (_selectedType != 'cash') ...[
                const SizedBox(height: 10),
                _input(_numberController, _selectedType == 'ewallet' ? 'Nomor E-Wallet / HP' : 'Nomor Rekening', 'Contoh: 8801234567', Icons.pin_outlined, borderColor, type: TextInputType.number),
              ],
              const SizedBox(height: 10),
              _input(_holderController, 'Atas Nama', 'Contoh: Toko Makmur', Icons.person_outline_rounded, borderColor),
              const SizedBox(height: 10),
              _input(_initialBalanceController, 'Saldo Awal', '0', Icons.savings_outlined, borderColor, isCurrency: true),
              if (isEditing) ...[
                const SizedBox(height: 10),
                _input(_currentBalanceController, 'Sesuaikan Saldo Saat Ini', '0', Icons.sync_alt_rounded, borderColor, isCurrency: true),
              ],
              const SizedBox(height: 18),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      side: BorderSide(color: borderColor),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text('Batal', style: TextStyle(fontWeight: FontWeight.w700, color: context.textMain)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text(_isSaving ? 'Menyimpan...' : (isEditing ? 'Simpan Perubahan' : 'Simpan Akun'), style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _typeCard(String type, String label, IconData icon, Color borderColor) {
    final isSelected = _selectedType == type;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedType = type),
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withValues(alpha: context.isDark ? 0.24 : 0.1) : context.subtleBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? AppColors.primary : borderColor, width: isSelected ? 1.5 : 1),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 18, color: isSelected ? AppColors.primary : context.textSub),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(fontSize: 10.5, fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600, color: isSelected ? AppColors.primary : context.textSub), maxLines: 1),
          ]),
        ),
      ),
    );
  }

  Widget _input(TextEditingController ctrl, String label, String hint, IconData icon, Color borderColor, {TextInputType type = TextInputType.text, bool isCurrency = false}) {
    return TextField(
      controller: ctrl,
      keyboardType: isCurrency ? TextInputType.number : type,
      textCapitalization: isCurrency || type == TextInputType.number ? TextCapitalization.none : TextCapitalization.words,
      inputFormatters: isCurrency ? [CurrencyTextInputFormatter()] : null,
      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: context.textMain),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixText: isCurrency ? 'Rp ' : null,
        prefixIcon: Icon(icon, size: 18, color: context.textSub),
        filled: true,
        fillColor: context.subtleBg,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: borderColor)),
      ),
    );
  }
}
