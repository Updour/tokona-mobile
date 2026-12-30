import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/modern_sheet_widgets.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/product/data/repositories/classification_repository.dart';
import 'package:tokona/features/product/presentation/controllers/classification_controller.dart';
import 'package:tokona/features/product/presentation/widgets/classification_list_tab.dart';

class CategoryTypeSheet extends ConsumerStatefulWidget {
  const CategoryTypeSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const CategoryTypeSheet(),
      );

  @override
  ConsumerState<CategoryTypeSheet> createState() => _CategoryTypeSheetState();
}

class _CategoryTypeSheetState extends ConsumerState<CategoryTypeSheet> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final storeId = ref.watch(authProvider).currentStore?.id ?? '';
    final state = ref.watch(classificationProvider);
    final mq = MediaQuery.of(context);
    final bottomInset = mq.viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
          constraints: BoxConstraints(maxHeight: (mq.size.height - bottomInset) * 0.88),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ModernSheetHeader(
                title: 'Kategori & Tipe',
                subtitle: '${state.categories.length} kategori • ${state.productTypes.length} tipe',
                icon: Icons.category_outlined,
                onClose: () => Navigator.pop(context),
              ),
              const SizedBox(height: 12),
              Container(
                height: 40,
                decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(13), border: Border.all(color: border, width: 0.8)),
                padding: const EdgeInsets.all(3),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
                  indicatorSize: TabBarIndicatorSize.tab,
                  labelColor: Colors.white,
                  unselectedLabelColor: context.textSub,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                  dividerColor: Colors.transparent,
                  tabs: [
                    Tab(text: 'Kategori (${state.categories.length})'),
                    Tab(text: 'Tipe (${state.productTypes.length})'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    ClassificationListTab(items: state.categories, defaultList: ClassificationRepository.defaultCategories, isCategory: true, storeId: storeId),
                    ClassificationListTab(items: state.productTypes, defaultList: ClassificationRepository.defaultProductTypes, isCategory: false, storeId: storeId),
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
