import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tokona/core/services/calendar_service.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/pos/presentation/controllers/cart_controller.dart';
import 'package:tokona/features/pos/presentation/controllers/held_cart_controller.dart';

class HoldCartDialog extends ConsumerStatefulWidget {
  final String? initialCustomerName;

  const HoldCartDialog({super.key, this.initialCustomerName});

  static Future<bool?> show(BuildContext context, {String? initialCustomerName}) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HoldCartDialog(initialCustomerName: initialCustomerName),
    );
  }

  @override
  ConsumerState<HoldCartDialog> createState() => _HoldCartDialogState();
}

class _HoldCartDialogState extends ConsumerState<HoldCartDialog> {
  static const _amber = Color(0xFFD97706);
  late final TextEditingController _nameController;
  final _phoneController = TextEditingController();
  final _noteController = TextEditingController();
  String _deliveryMethod = 'pickup';
  DateTime? _plannedDate;
  bool _addToCalendar = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialCustomerName ?? '');
    _plannedDate = DateTime.now().add(const Duration(days: 1));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    HapticFeedback.lightImpact();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _plannedDate ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) setState(() => _plannedDate = picked);
  }

  void _handleHold() async {
    final cart = ref.read(cartProvider);
    if (cart.isEmpty) return AppToast.showWarning(context, 'Keranjang masih kosong');

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final note = _noteController.text.trim();

    ref.read(heldCartProvider.notifier).holdCart(
          cart: cart,
          customerName: name.isNotEmpty ? name : 'Pelanggan Umum',
          customerPhone: phone.isNotEmpty ? phone : null,
          deliveryMethod: _deliveryMethod,
          plannedDate: _plannedDate,
          note: note.isNotEmpty ? note : null,
        );

    ref.read(cartProvider.notifier).clearCart();
    Navigator.of(context).pop(true);

    if (_addToCalendar && _plannedDate != null) {
      final methodText = _deliveryMethod == 'delivery' ? 'Diantar' : 'Ambil di Toko';
      final title = 'Booking $methodText: ${name.isNotEmpty ? name : "Pelanggan"}';
      final itemsSummary = cart.items.map((i) => '${i.product.name} (${i.quantity.toStringAsFixed(0)})').join(', ');
      await CalendarService.addEventToCalendar(
        title: title,
        description: 'Barang: $itemsSummary${note.isNotEmpty ? "\nCatatan: $note" : ""}',
        plannedDate: _plannedDate!,
      );
    }

    if (mounted) AppToast.showSuccess(context, 'Pesanan & stok berhasil diamankan');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final borderColor = isDark ? const Color(0xFF334155) : AppColors.border;

    return SafeArea(
      top: false,
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.90),
        padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + MediaQuery.of(context).viewInsets.bottom),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: borderColor, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 14),
              Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: _amber.withValues(alpha: isDark ? 0.22 : 0.14), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.bookmark_add_rounded, color: _amber, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Booking', style: AppTypography.headingSmall.copyWith(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text('Amankan stok agar tidak terjual ke pembeli lain', style: TextStyle(fontSize: 11.5, color: context.textSub)),
                ])),
                IconButton(icon: Icon(Icons.close_rounded, color: context.textSub), onPressed: () => Navigator.of(context).pop(false)),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                _methodTile('Ambil di Toko', Icons.storefront_rounded, _deliveryMethod == 'pickup', () => setState(() => _deliveryMethod = 'pickup'), borderColor),
                const SizedBox(width: 10),
                _methodTile('Diantar (COD)', Icons.two_wheeler_rounded, _deliveryMethod == 'delivery', () => setState(() => _deliveryMethod = 'delivery'), borderColor),
              ]),
              const SizedBox(height: 14),
              _input(_nameController, 'Nama Pelanggan', 'Contoh: Bu Siti / Mas Budi', Icons.person_outline_rounded, borderColor),
              const SizedBox(height: 10),
              _input(_phoneController, 'No. WhatsApp (Opsional)', '0812xxxx untuk kirim pengingat', Icons.phone_outlined, borderColor, type: TextInputType.phone),
              const SizedBox(height: 10),
              _buildDatePickerTile(borderColor),
              const SizedBox(height: 10),
              _input(
                _noteController,
                _deliveryMethod == 'delivery' ? 'Alamat Antar' : 'Catatan',
                _deliveryMethod == 'delivery' ? 'Contoh: Jl. Mawar No. 4' : 'Contoh: Titip sampai sore',
                Icons.edit_note_rounded,
                borderColor,
                maxLines: 2,
              ),
              const SizedBox(height: 6),
              SwitchListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                activeThumbColor: _amber,
                title: Text('Pasang pengingat di Kalender HP', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: context.textMain)),
                value: _addToCalendar,
                onChanged: (v) => setState(() => _addToCalendar = v),
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(false),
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
                  child: ElevatedButton.icon(
                    onPressed: _handleHold,
                    icon: const Icon(Icons.bookmark_added_rounded, size: 18, color: Colors.white),
                    label: const Text('Simpan Booking', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _amber,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _methodTile(String label, IconData icon, bool isSelected, VoidCallback onTap, Color borderColor) {
    return Expanded(
      child: InkWell(
        onTap: () { HapticFeedback.selectionClick(); onTap(); },
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
          decoration: BoxDecoration(
            color: isSelected ? _amber.withValues(alpha: context.isDark ? 0.22 : 0.12) : context.subtleBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isSelected ? _amber : borderColor, width: isSelected ? 1.5 : 1),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, size: 17, color: isSelected ? _amber : context.textSub),
            const SizedBox(width: 6),
            Flexible(child: Text(label, style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600, color: isSelected ? _amber : context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis)),
          ]),
        ),
      ),
    );
  }

  Widget _input(TextEditingController ctrl, String label, String hint, IconData icon, Color borderColor, {TextInputType type = TextInputType.text, int maxLines = 1}) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      maxLines: maxLines,
      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: context.textMain),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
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

  Widget _buildDatePickerTile(Color borderColor) {
    final dateStr = _plannedDate != null ? DateFormat('EEEE, d MMM yyyy', 'id_ID').format(_plannedDate!) : 'Pilih Hari / Tanggal';
    return InkWell(
      onTap: _pickDate,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: borderColor)),
        child: Row(children: [
          const Icon(Icons.event_rounded, size: 18, color: _amber),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_deliveryMethod == 'delivery' ? 'Rencana Jadwal Antar' : 'Rencana Jadwal Ambil', style: TextStyle(fontSize: 10.5, color: context.textSub)),
            Text(dateStr, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
          ])),
          Icon(Icons.calendar_month_outlined, size: 18, color: context.textSub),
        ]),
      ),
    );
  }
}
