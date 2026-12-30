import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/customer/presentation/controllers/customer_controller.dart';
import 'package:tokona/features/pos/presentation/controllers/held_cart_controller.dart';
import 'package:tokona/features/pos/presentation/controllers/sale_history_controller.dart';
import 'package:tokona/features/pos/presentation/widgets/add_scheduled_reminder_dialog.dart';
import 'package:tokona/features/pos/presentation/widgets/reminder_tab_helpers.dart';
import 'package:tokona/features/pos/presentation/widgets/scheduled_backup_tab.dart';
import 'package:tokona/features/pos/presentation/widgets/wa_history_tab_view.dart';

class ScheduledReminderSheet extends ConsumerStatefulWidget {
  final int initialTab;

  const ScheduledReminderSheet({super.key, this.initialTab = 0});

  static Future<void> show(BuildContext context, {int initialTab = 0}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.4),
      builder: (_) => ScheduledReminderSheet(initialTab: initialTab),
    );
  }

  @override
  ConsumerState<ScheduledReminderSheet> createState() => _ScheduledReminderSheetState();
}

class _ScheduledReminderSheetState extends ConsumerState<ScheduledReminderSheet> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this, initialIndex: widget.initialTab.clamp(0, 3));
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final storeId = ref.read(authProvider).currentStore?.id;
      if (storeId != null) {
        ref.read(customerListProvider.notifier).loadCustomers(storeId);
        ref.read(saleHistoryControllerProvider.notifier).loadSales(storeId);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = ref.watch(authProvider).currentStore;
    final storeName = store?.name ?? 'Tokona Store';
    final heldOrders = ref.watch(heldCartProvider);
    final sales = ref.watch(saleHistoryControllerProvider).sales;
    final customers = ref.watch(customerListProvider).customers;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final kasbonSales = sales.where((s) => s.isKasbon && !s.isVoided).toList();
    final totalCount = heldOrders.length + kasbonSales.length;
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.12),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            'Jadwal & Pengingat',
                            style: AppTypography.headingSmall.copyWith(fontSize: 15.5, fontWeight: FontWeight.w800, color: context.textMain),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(16), border: Border.all(color: border)),
                          child: Text('$totalCount', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: context.textSub)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: () => AddScheduledReminderDialog.show(context),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: isDark ? 0.18 : 0.10),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: accent.withValues(alpha: 0.4)),
                      ),
                      child: Text('+ Tambah', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent)),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.close_rounded, color: context.textSub, size: 19),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                height: 38,
                decoration: BoxDecoration(
                  color: context.subtleBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: border, width: 0.8),
                ),
                padding: const EdgeInsets.all(3),
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelPadding: const EdgeInsets.symmetric(horizontal: 12),
                  indicator: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.05), blurRadius: 4, offset: const Offset(0, 1))],
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: context.textMain,
                  unselectedLabelColor: context.textSub,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11.5),
                  unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11.5),
                  dividerColor: Colors.transparent,
                  tabs: [
                    Tab(text: 'Ambil (${heldOrders.length})'),
                    Tab(text: 'Kasbon (${kasbonSales.length})'),
                    const Tab(text: 'Riwayat WA'),
                    const Tab(text: 'Backup'),
                  ],
                ),
              ),
              if (_tabController.index != 3) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
                  style: TextStyle(fontSize: 12.5, color: context.textMain),
                  decoration: InputDecoration(
                    hintText: 'Cari pelanggan atau nomor nota...',
                    hintStyle: TextStyle(fontSize: 12, color: context.textSub),
                    prefixIcon: Icon(Icons.search_rounded, size: 17, color: context.textSub),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear_rounded, size: 15, color: context.textSub),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    isDense: true,
                    filled: true,
                    fillColor: context.subtleBg,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border, width: 0.8)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: border, width: 0.8)),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    ReminderBookingTabView(
                      allOrders: heldOrders,
                      storeName: storeName,
                      today: today,
                      searchQuery: _searchQuery,
                      onOrderRestored: () => Navigator.of(context).pop(),
                    ),
                    ReminderKasbonTabView(
                      allSales: kasbonSales,
                      customers: customers,
                      storeName: storeName,
                      now: now,
                      searchQuery: _searchQuery,
                    ),
                    WaHistoryTabView(
                      heldOrders: heldOrders,
                      kasbonSales: kasbonSales,
                      customers: customers,
                      storeName: storeName,
                      searchQuery: _searchQuery,
                    ),
                    const ScheduledBackupTab(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
