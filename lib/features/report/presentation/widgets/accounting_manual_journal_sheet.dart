import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/report/domain/models/accounting_journal_models.dart';

class AccountingManualJournalSheet extends StatefulWidget {
  final Future<void> Function(JournalEntry entry) onSave;

  const AccountingManualJournalSheet({super.key, required this.onSave});

  static Future<void> show(BuildContext context, {required Future<void> Function(JournalEntry entry) onSave}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AccountingManualJournalSheet(onSave: onSave),
    );
  }

  @override
  State<AccountingManualJournalSheet> createState() => _AccountingManualJournalSheetState();
}

class _AccountingManualJournalSheetState extends State<AccountingManualJournalSheet> {
  String _debitCode = '6-100';
  String _creditCode = '1-100';
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final amount = CurrencyFormatter.parse(_amountCtrl.text);
    final desc = _descCtrl.text.trim();
    if (_debitCode == _creditCode) {
      setState(() => _error = 'Akun Debit dan Kredit tidak boleh sama.');
      return;
    }
    if (amount <= 0) {
      setState(() => _error = 'Nominal harus lebih dari 0.');
      return;
    }
    if (desc.isEmpty) {
      setState(() => _error = 'Isi keterangan transaksi terlebih dahulu.');
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final dAcc = ChartOfAccount.lookup(_debitCode);
    final cAcc = ChartOfAccount.lookup(_creditCode);
    final entry = JournalEntry(
      id: 'man-${DateTime.now().millisecondsSinceEpoch}',
      date: DateTime.now(),
      refNo: 'MAN-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}',
      description: desc,
      source: 'IMPORT',
      lines: [
        JournalLine(accountCode: dAcc.code, accountName: dAcc.name, debit: amount),
        JournalLine(accountCode: cAcc.code, accountName: cAcc.name, credit: amount),
      ],
    );
    await widget.onSave(entry);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : AppColors.border;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 12),
                Text('Catat Jurnal Manual', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
                Text('Penyesuaian sewa, penyusutan, atau koreksi akun', style: TextStyle(fontSize: 11, color: context.textSub)),
                const SizedBox(height: 14),
                _accountDropdown(context, 'Akun Debit', _debitCode, border, (v) => setState(() => _debitCode = v)),
                const SizedBox(height: 10),
                _accountDropdown(context, 'Akun Kredit', _creditCode, border, (v) => setState(() => _creditCode = v)),
                const SizedBox(height: 10),
                TextField(
                  controller: _amountCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [CurrencyTextInputFormatter()],
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: context.textMain),
                  decoration: InputDecoration(
                    labelText: 'Nominal (Rp)',
                    prefixText: 'Rp ',
                    filled: true,
                    fillColor: context.subtleBg,
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border)),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _descCtrl,
                  style: TextStyle(fontSize: 13, color: context.textMain),
                  decoration: InputDecoration(
                    labelText: 'Keterangan',
                    hintText: 'Misal: Bayar listrik toko',
                    filled: true,
                    fillColor: context.subtleBg,
                    isDense: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border)),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 8),
                  Text(_error!, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.error)),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving ? null : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _saving ? null : _submit,
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                        child: Text(_saving ? 'Menyimpan...' : 'Simpan Jurnal', style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _accountDropdown(BuildContext context, String label, String value, Color border, ValueChanged<String> onChanged) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      dropdownColor: context.surfaceColor,
      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: context.textMain),
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: context.subtleBg,
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border)),
      ),
      items: ChartOfAccount.defaultAccounts
          .map((a) => DropdownMenuItem(value: a.code, child: Text('${a.code} • ${a.name}')))
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}
