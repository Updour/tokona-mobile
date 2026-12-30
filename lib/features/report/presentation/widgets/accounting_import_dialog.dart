import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/report/data/services/accounting_csv_service.dart';
import 'package:tokona/features/report/domain/models/accounting_journal_models.dart';

class AccountingImportDialog extends StatefulWidget {
  final Future<void> Function(List<JournalEntry> entries) onImport;

  const AccountingImportDialog({super.key, required this.onImport});

  static Future<void> show(BuildContext context, {required Future<void> Function(List<JournalEntry> entries) onImport}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AccountingImportDialog(onImport: onImport),
    );
  }

  @override
  State<AccountingImportDialog> createState() => _AccountingImportDialogState();
}

class _AccountingImportDialogState extends State<AccountingImportDialog> {
  final _ctrl = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final parsed = AccountingCsvService.parseJournalCsv(_ctrl.text);
    if (parsed.error != null) {
      setState(() => _error = parsed.error);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    await widget.onImport(parsed.entries);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : AppColors.border;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Impor Jurnal CSV', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
                          Text('Format: Tanggal,No Bukti,Kode Akun,Nama Akun,Keterangan,Debit,Kredit', style: TextStyle(fontSize: 10, color: context.textSub)),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        _ctrl.text = AccountingCsvService.sampleTemplate;
                        setState(() => _error = null);
                      },
                      child: Text('Contoh', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: accent)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _ctrl,
                  maxLines: 6,
                  style: TextStyle(fontSize: 11.5, color: context.textMain, fontFamily: 'monospace'),
                  decoration: InputDecoration(
                    hintText: 'Tempel data CSV jurnal di sini...',
                    hintStyle: TextStyle(color: context.textSub),
                    filled: true,
                    fillColor: context.subtleBg,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border)),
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
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _saving ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(_saving ? 'Menyimpan...' : 'Impor Jurnal', style: const TextStyle(fontWeight: FontWeight.w700)),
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
}
