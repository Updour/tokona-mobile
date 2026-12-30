import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_dialog.dart';
import 'package:tokona/core/widgets/modern_sheet_widgets.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/supplier/domain/models/supplier_model.dart';
import 'package:tokona/features/supplier/presentation/controllers/supplier_controller.dart';
import 'package:tokona/features/supplier/presentation/widgets/add_supplier_bottom_sheet.dart';
import 'package:tokona/features/supplier/presentation/widgets/supplier_card.dart';

class SupplierListBottomSheet extends ConsumerStatefulWidget {
  final ValueChanged<SupplierModel>? onSelect;

  const SupplierListBottomSheet({super.key, this.onSelect});

  static Future<SupplierModel?> show(BuildContext context, {ValueChanged<SupplierModel>? onSelect}) =>
      showModalBottomSheet<SupplierModel>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => SupplierListBottomSheet(onSelect: onSelect),
      );

  @override
  ConsumerState<SupplierListBottomSheet> createState() => _SupplierListBottomSheetState();
}

class _SupplierListBottomSheetState extends ConsumerState<SupplierListBottomSheet> {
  final _searchController = TextEditingController();
  bool _isSearchVisible = false;
  String _selectedType = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final storeId = ref.read(authProvider).currentStore?.id;
      if (storeId != null) ref.read(supplierListProvider.notifier).loadSuppliers(storeId);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId != null) ref.read(supplierListProvider.notifier).loadSuppliers(storeId, type: _selectedType, searchQuery: query);
  }

  void _changeType(String type) {
    setState(() => _selectedType = type);
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId != null) ref.read(supplierListProvider.notifier).loadSuppliers(storeId, type: type, searchQuery: _searchController.text);
  }

  Future<void> _handleDelete(String id, String name) async {
    final confirmed = await AppDialog.showConfirmation(
      context,
      title: 'Hapus Supplier',
      message: 'Hapus data supplier "$name"?',
      confirmText: 'Hapus',
      isDestructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (confirmed == true) ref.read(supplierListProvider.notifier).deleteSupplier(id);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final state = ref.watch(supplierListProvider);
    final storeId = ref.watch(authProvider).currentStore?.id ?? '';
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final mq = MediaQuery.of(context);
    final bottomInset = mq.viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          constraints: BoxConstraints(maxHeight: (mq.size.height - bottomInset) * 0.88),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ModernSheetHeader(
                title: 'Supplier',
                subtitle: '${state.suppliers.length} rekanan terdaftar',
                icon: Icons.business_outlined,
                onClose: () => Navigator.of(context).pop(),
                trailingAction: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _iconBtn(context, icon: _isSearchVisible ? Icons.search_off_rounded : Icons.search_rounded, active: _isSearchVisible, onTap: () {
                      setState(() {
                        _isSearchVisible = !_isSearchVisible;
                        if (!_isSearchVisible && _searchController.text.isNotEmpty) {
                          _searchController.clear();
                          _onSearch('');
                        }
                      });
                    }),
                    const SizedBox(width: 6),
                    Material(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => AddSupplierBottomSheet.show(context, onCreate: (dto) => ref.read(supplierListProvider.notifier).createSupplier(storeId, dto)),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.add_rounded, size: 15, color: Colors.white),
                            SizedBox(width: 3),
                            Text('Tambah', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white)),
                          ]),
                        ),
                      ),
                    ),
                  ],
                ),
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
                    onChanged: _onSearch,
                    decoration: InputDecoration(
                      hintText: 'Cari nama supplier atau sales...',
                      hintStyle: TextStyle(fontSize: 12, color: context.textSub),
                      icon: Icon(Icons.search_rounded, size: 18, color: accent),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(icon: Icon(Icons.close_rounded, size: 15, color: context.textSub), onPressed: () { _searchController.clear(); _onSearch(''); })
                          : null,
                      border: InputBorder.none,
                      filled: false,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 9),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              ModernFilterChips<String>(
                items: const [('all', 'Semua'), ('offline', 'Offline'), ('online', 'Online')],
                selectedValue: _selectedType,
                onSelected: _changeType,
              ),
              const SizedBox(height: 10),
              Expanded(
                child: state.isLoading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                    : state.suppliers.isEmpty
                        ? _buildEmptyState()
                        : ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            itemCount: state.suppliers.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 9),
                            itemBuilder: (_, idx) {
                              final s = state.suppliers[idx];
                              return SupplierCard(
                                supplier: s,
                                onTap: () {
                                  if (widget.onSelect != null) {
                                    widget.onSelect!(s);
                                    Navigator.of(context).pop(s);
                                  }
                                },
                                onEdit: () => AddSupplierBottomSheet.show(context, supplierToEdit: s, onUpdate: (dto) => ref.read(supplierListProvider.notifier).updateSupplier(s.id, dto)),
                                onDelete: () => _handleDelete(s.id, s.name),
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

  Widget _iconBtn(BuildContext context, {required IconData icon, required bool active, required VoidCallback onTap}) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    return Material(
      color: active ? AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.10) : context.subtleBg,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(borderRadius: BorderRadius.circular(10), onTap: onTap, child: SizedBox(width: 34, height: 34, child: Icon(icon, size: 18, color: active ? accent : context.textMain))),
    );
  }

  Widget _buildEmptyState() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.business_outlined, size: 40, color: context.textSub.withValues(alpha: 0.7)),
            const SizedBox(height: 8),
            Text('Belum ada supplier', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: context.textMain)),
            const SizedBox(height: 2),
            Text('Tambahkan distributor atau toko online langganan', style: TextStyle(fontSize: 11, color: context.textSub)),
          ],
        ),
      );
}
