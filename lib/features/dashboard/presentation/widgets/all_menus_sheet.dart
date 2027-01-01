import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/providers/alert_notification_provider.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/modern_sheet_widgets.dart';
import 'package:tokona/features/dashboard/domain/models/shortcut_menu_item.dart';
import 'package:tokona/features/dashboard/presentation/controllers/shortcut_controller.dart';
import 'package:tokona/features/dashboard/presentation/widgets/all_menus_category_section.dart';
import 'package:tokona/features/pos/presentation/controllers/held_cart_controller.dart';
import 'package:tokona/features/purchase/presentation/controllers/active_orders_controller.dart';

class AllMenusSheet extends ConsumerStatefulWidget {
  final ValueChanged<int>? onNavigateTab;

  const AllMenusSheet({super.key, this.onNavigateTab});

  static Future<void> show(BuildContext context, {ValueChanged<int>? onNavigateTab}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AllMenusSheet(onNavigateTab: onNavigateTab),
    );
  }

  @override
  ConsumerState<AllMenusSheet> createState() => _AllMenusSheetState();
}

class _AllMenusSheetState extends ConsumerState<AllMenusSheet> {
  bool _isEditMode = false;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pinnedIds = ref.watch(shortcutControllerProvider);
    final alerts = ref.watch(alertNotificationProvider);
    final activeOrders = ref.watch(activeOrdersProvider);
    final heldOrders = ref.watch(heldCartProvider);
    final isDark = context.isDark;
    final q = _searchQuery.trim().toLowerCase();

    const categories = [
      'Kasir & Penjualan',
      'Produk & Inventaris',
      'Keuangan & Laporan',
      'Pelanggan & Relasi',
    ];

    final sections = <Widget>[];
    for (final cat in categories) {
      final list = AppShortcutRegistry.all.where((e) {
        if (e.category != cat) return false;
        if (q.isEmpty) return true;
        return e.label.toLowerCase().contains(q) || e.description.toLowerCase().contains(q);
      }).toList();
      if (list.isEmpty) continue;
      sections.add(
        AllMenusCategorySection(
          category: cat,
          items: list,
          pinnedIds: pinnedIds,
          isEditMode: _isEditMode,
          alerts: alerts,
          activeOrdersCount: activeOrders.length,
          heldOrdersCount: heldOrders.length,
          onNavigateTab: widget.onNavigateTab,
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.38 : 0.12), blurRadius: 24, offset: const Offset(0, -4)),
        ],
      ),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.90),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            _buildHeader(pinnedIds.length),
            _buildSearchBar(isDark),
            if (_isEditMode) _buildEditHint(pinnedIds.length),
            Expanded(
              child: sections.isEmpty
                  ? Center(
                      child: Text('Menu "$_searchQuery" tidak ditemukan', style: TextStyle(fontSize: 13, color: context.textSub)),
                    )
                  : ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
                      children: sections,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(bool isDark) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: context.subtleBg,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE2E8F0), width: 0.8),
        ),
        child: Row(
          children: [
            Icon(Icons.search_rounded, size: 18, color: context.textSub),
            const SizedBox(width: 8),
            Expanded(
              child: Theme(
                data: Theme.of(context).copyWith(
                  inputDecorationTheme: const InputDecorationTheme(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                  ),
                ),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _searchQuery = v),
                  style: TextStyle(fontSize: 13, color: context.textMain),
                  decoration: InputDecoration.collapsed(
                    hintText: 'Cari fitur atau menu...',
                    hintStyle: TextStyle(fontSize: 12.5, color: context.textSub),
                  ),
                ),
              ),
            ),
            if (_searchQuery.isNotEmpty)
              GestureDetector(
                onTap: () {
                  _searchCtrl.clear();
                  setState(() => _searchQuery = '');
                },
                child: Icon(Icons.close_rounded, size: 17, color: context.textSub),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(int pinnedCount) {
    final isDark = context.isDark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
      child: ModernSheetHeader(
        title: 'Semua Menu',
        subtitle: _isEditMode ? '$pinnedCount pintasan aktif' : 'Jelajahi fitur Tokona',
        icon: Icons.grid_view_rounded,
        onClose: () => Navigator.of(context).pop(),
        trailingAction: TextButton.icon(
          onPressed: () {
            HapticFeedback.selectionClick();
            setState(() => _isEditMode = !_isEditMode);
          },
          style: TextButton.styleFrom(
            backgroundColor: _isEditMode ? AppColors.primary : context.subtleBg,
            foregroundColor: _isEditMode ? Colors.white : (isDark ? Colors.white : AppColors.primaryDark),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
              side: BorderSide(color: _isEditMode ? AppColors.primary : (isDark ? Colors.white12 : const Color(0xFFE2E8F0))),
            ),
          ),
          icon: Icon(_isEditMode ? Icons.check_rounded : Icons.tune_rounded, size: 14),
          label: Text(_isEditMode ? 'Selesai' : 'Atur', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  Widget _buildEditHint(int pinnedCount) {
    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF60A5FA) : const Color(0xFF2563EB);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: isDark ? 0.35 : 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.touch_app_rounded, color: accent, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text('Ketuk kartu untuk pasang di Beranda ($pinnedCount dipilih).', style: TextStyle(fontSize: 11, color: context.textMain, fontWeight: FontWeight.w600)),
          ),
          TextButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              ref.read(shortcutControllerProvider.notifier).resetToDefault();
            },
            style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap),
            child: Text('Reset', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent)),
          ),
        ],
      ),
    );
  }
}
