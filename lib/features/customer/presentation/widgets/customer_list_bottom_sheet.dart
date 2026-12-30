import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/services/native_contact_service.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/core/widgets/app_dialog.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/customer/domain/dtos/create_customer_dto.dart';
import 'package:tokona/features/customer/domain/models/customer_model.dart';
import 'package:tokona/features/customer/presentation/controllers/customer_controller.dart';
import 'package:tokona/features/customer/presentation/widgets/add_customer_bottom_sheet.dart';
import 'package:tokona/features/customer/presentation/widgets/customer_card.dart';
import 'package:tokona/features/customer/presentation/widgets/customer_filter_chip_bar.dart';
import 'package:tokona/features/customer/presentation/widgets/customer_kasbon_banner.dart';

class CustomerListBottomSheet extends ConsumerStatefulWidget {
  const CustomerListBottomSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const CustomerListBottomSheet(),
      );

  @override
  ConsumerState<CustomerListBottomSheet> createState() => _CustomerListBottomSheetState();
}

class _CustomerListBottomSheetState extends ConsumerState<CustomerListBottomSheet> {
  final _searchController = TextEditingController();
  bool _isSearchVisible = false;
  String _searchQuery = '';
  String _selectedFilter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final store = ref.read(authProvider).currentStore;
      if (store != null) ref.read(customerListProvider.notifier).loadCustomers(store.id);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CustomerModel> _filterCustomers(List<CustomerModel> list) {
    final q = _searchQuery.trim().toLowerCase();
    return list.where((c) {
      if (_selectedFilter == 'kasbon' && !c.hasReceivable) return false;
      if (_selectedFilter != 'all' && _selectedFilter != 'kasbon' && c.customerType != _selectedFilter) return false;
      if (q.isEmpty) return true;
      return c.name.toLowerCase().contains(q) || (c.phone?.toLowerCase().contains(q) ?? false) || (c.address?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  Future<void> _handleImportContact(String storeId) async {
    final picked = await NativeContactService.pickContact();
    if (picked == null || !mounted) return;
    final existing = ref.read(customerListProvider).customers;
    final isDup = existing.any((c) => (picked.phone.isNotEmpty && c.phone?.trim() == picked.phone) || c.name.trim().toLowerCase() == picked.name.trim().toLowerCase());
    if (isDup) {
      AppToast.showWarning(context, 'Kontak "${picked.name}" sudah terdaftar');
      return;
    }
    final created = await ref.read(customerListProvider.notifier).createCustomer(storeId, CreateCustomerDto(name: picked.name, phone: picked.phone.isEmpty ? null : picked.phone));
    if (mounted && created != null) AppToast.showSuccess(context, '"${created.name}" disimpan ke pelanggan');
  }

  Future<void> _handleDelete(CustomerModel customer) async {
    final confirmed = await AppDialog.showConfirmation(
      context,
      title: 'Hapus Pelanggan',
      message: 'Hapus data "${customer.name}"? Riwayat kasbon ikut terhapus.',
      confirmText: 'Hapus',
      cancelText: 'Batal',
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (confirmed == true && mounted) {
      final ok = await ref.read(customerListProvider.notifier).deleteCustomer(customer.id);
      if (mounted && ok) AppToast.showSuccess(context, 'Data pelanggan dihapus');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final store = ref.watch(authProvider).currentStore;
    final state = ref.watch(customerListProvider);
    final filtered = _filterCustomers(state.customers);
    final totalKasbon = state.customers.fold<double>(0.0, (acc, c) => acc + c.receivableBalance);
    final mq = MediaQuery.of(context);
    final bottomInset = mq.viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          constraints: BoxConstraints(maxHeight: (mq.size.height - bottomInset) * 0.90),
          child: Column(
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
                        Text('Pelanggan', style: AppTypography.headingSmall.copyWith(fontSize: 16.5, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text('${filtered.length} kontak tersimpan', style: TextStyle(fontSize: 11, color: context.textSub)),
                      ],
                    ),
                  ),
                  _headerIcon(context, icon: _isSearchVisible ? Icons.search_off_rounded : Icons.search_rounded, active: _isSearchVisible, tooltip: 'Cari', onTap: () {
                    setState(() {
                      _isSearchVisible = !_isSearchVisible;
                      if (!_isSearchVisible && _searchQuery.isNotEmpty) {
                        _searchController.clear();
                        _searchQuery = '';
                      }
                    });
                  }),
                  const SizedBox(width: 6),
                  _headerIcon(context, icon: Icons.contact_phone_rounded, active: false, iconColor: accent, tooltip: 'Import Kontak', onTap: store == null ? null : () => _handleImportContact(store.id)),
                  const SizedBox(width: 6),
                  Material(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(11),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(11),
                      onTap: store == null ? null : () => AddCustomerBottomSheet.show(context, onCreate: (dto) => ref.read(customerListProvider.notifier).createCustomer(store.id, dto)),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.person_add_rounded, size: 14, color: Colors.white),
                          SizedBox(width: 4),
                          Text('Tambah', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white)),
                        ]),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(icon: Icon(Icons.close_rounded, color: context.textSub, size: 20), padding: EdgeInsets.zero, constraints: const BoxConstraints(minWidth: 32, minHeight: 32), onPressed: () => Navigator.of(context).pop()),
                ],
              ),
              if (_isSearchVisible) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: accent.withValues(alpha: 0.45))),
                  child: TextField(
                    controller: _searchController,
                    autofocus: true,
                    style: TextStyle(fontSize: 12.5, color: context.textMain),
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Cari nama, no. HP, alamat...',
                      hintStyle: TextStyle(fontSize: 12, color: context.textSub),
                      icon: Icon(Icons.search_rounded, size: 18, color: accent),
                      suffixIcon: _searchQuery.isNotEmpty ? IconButton(icon: Icon(Icons.close_rounded, size: 15, color: context.textSub), onPressed: () { _searchController.clear(); setState(() => _searchQuery = ''); }) : null,
                      border: InputBorder.none,
                      filled: false,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 9),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              CustomerKasbonBanner(totalKasbon: totalKasbon, onTap: () => setState(() => _selectedFilter = 'kasbon')),
              CustomerFilterChipBar(selectedFilter: _selectedFilter, onFilterChanged: (key) => setState(() => _selectedFilter = key)),
              const SizedBox(height: 8),
              Expanded(
                child: state.isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                    : filtered.isEmpty
                        ? _buildEmptyState()
                        : ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            itemCount: filtered.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 9),
                            itemBuilder: (_, idx) {
                              final c = filtered[idx];
                              return CustomerCard(
                                customer: c,
                                onEdit: () => AddCustomerBottomSheet.show(context, customerToEdit: c, onUpdate: (dto) => ref.read(customerListProvider.notifier).updateCustomer(c.id, dto)),
                                onDelete: () => _handleDelete(c),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _headerIcon(BuildContext context, {required IconData icon, required bool active, Color? iconColor, required String tooltip, VoidCallback? onTap}) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    return Material(
      color: active ? AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.10) : context.subtleBg,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Tooltip(message: tooltip, child: SizedBox(width: 34, height: 34, child: Icon(icon, size: 17, color: iconColor ?? (active ? accent : context.textMain)))),
      ),
    );
  }

  Widget _buildEmptyState() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people_outline_rounded, size: 42, color: context.textSub.withValues(alpha: 0.7)),
            const SizedBox(height: 8),
            Text(_searchQuery.isNotEmpty ? 'Pelanggan tidak ditemukan' : 'Belum ada pelanggan', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: context.textMain)),
            const SizedBox(height: 3),
            Text(_searchQuery.isNotEmpty ? 'Tidak ada hasil untuk "$_searchQuery"' : 'Tap Tambah atau Import Kontak', style: TextStyle(fontSize: 11, color: context.textSub), textAlign: TextAlign.center),
          ],
        ),
      );
}
