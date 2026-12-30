import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/services/local_push_notification_service.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/core/widgets/modern_animations.dart';
import 'package:tokona/features/ai_copilot/presentation/widgets/ai_copilot_bubble.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/auth/presentation/screens/auth_screen.dart';
import 'package:tokona/features/customer/presentation/controllers/customer_controller.dart';
import 'package:tokona/features/customer/presentation/widgets/kasbon_due_monitor_sheet.dart';
import 'package:tokona/features/dashboard/presentation/widgets/akun_tab_view.dart';
import 'package:tokona/features/dashboard/presentation/widgets/beranda_tab_view.dart';
import 'package:tokona/features/dashboard/presentation/widgets/custom_floating_bottom_nav.dart';
import 'package:tokona/features/dashboard/presentation/widgets/kasir_tab_view.dart';
import 'package:tokona/features/dashboard/presentation/widgets/laporan_tab_view.dart';
import 'package:tokona/features/dashboard/presentation/widgets/produk_tab_view.dart';
import 'package:tokona/features/payment/presentation/widgets/paylater_bill_monitor_sheet.dart';
import 'package:tokona/features/pos/presentation/controllers/sale_history_controller.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/purchase/data/services/shopee_notification_service.dart';
import 'package:tokona/features/purchase/presentation/widgets/incoming_orders_sheet.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';
import 'package:tokona/features/settings/presentation/controllers/app_lock_controller.dart';
import 'package:tokona/features/settings/presentation/widgets/app_lock_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  final bool preloaded;
  const DashboardScreen({super.key, this.preloaded = false});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  final List<int> _tabHistory = [];
  DateTime? _lastBackPressTime;

  void _handleNotificationPayload(String? payload) {
    if (!mounted || payload == null || payload.isEmpty) return;
    if (payload == 'stock') _onSelectTab(1);
    if (payload == 'incoming') IncomingOrdersSheet.show(context);
    if (payload == 'paylater') PaylaterBillMonitorSheet.show(context);
    if (payload == 'kasbon') KasbonDueMonitorSheet.show(context);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    LocalPushNotificationService.instance.onTapPayload = _handleNotificationPayload;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pending = LocalPushNotificationService.instance.pendingPayload;
      if (pending != null) {
        LocalPushNotificationService.instance.pendingPayload = null;
        _handleNotificationPayload(pending);
      }
      final storeId = ref.read(authProvider).currentStore?.id;
      if (storeId != null) {
        ref.read(shopeeNotificationServiceProvider).startListening(storeId);
      }
      if (!widget.preloaded && storeId != null) {
        ref.read(productListProvider.notifier).loadProducts(storeId);
        ref.read(reportControllerProvider.notifier).loadReport(storeId);
        ref.read(saleHistoryControllerProvider.notifier).loadSales(storeId);
        ref.read(customerListProvider.notifier).loadCustomers(storeId);
      }
    });
  }

  @override
  void dispose() {
    if (LocalPushNotificationService.instance.onTapPayload == _handleNotificationPayload) {
      LocalPushNotificationService.instance.onTapPayload = null;
    }
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      ref.read(appLockProvider.notifier).lockApp();
    }
  }

  void _onSelectTab(int index) {
    if (_currentIndex != index) {
      setState(() {
        _tabHistory.remove(index);
        _tabHistory.add(_currentIndex);
        _currentIndex = index;
      });
    }
  }

  void _handlePopInvoked(bool didPop) {
    if (didPop) return;

    // 1. Navigasi mundur sesuai histori klik tab
    if (_tabHistory.isNotEmpty) {
      final prevTab = _tabHistory.removeLast();
      setState(() => _currentIndex = prevTab);
      return;
    }

    // 2. Jika bukan di Beranda, kembali ke Beranda (tab 0)
    if (_currentIndex != 0) {
      setState(() => _currentIndex = 0);
      return;
    }

    // 3. Jika sudah di Beranda, tekan 2x berturut-turut untuk keluar aplikasi
    final now = DateTime.now();
    if (_lastBackPressTime == null || now.difference(_lastBackPressTime!) > const Duration(seconds: 2)) {
      _lastBackPressTime = now;
      HapticFeedback.lightImpact();
      AppToast.showInfo(context, 'Tekan sekali lagi untuk keluar dari Tokona');
      return;
    }

    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider.select((s) => s.currentStore?.id), (prev, next) {
      if (next != null && next != prev) {
        ref.read(productListProvider.notifier).loadProducts(next);
        ref.read(reportControllerProvider.notifier).loadReport(next);
        ref.read(saleHistoryControllerProvider.notifier).loadSales(next);
        ref.read(customerListProvider.notifier).loadCustomers(next);
      }
    });

    ref.listen(authProvider.select((s) => s.isAuthenticated), (prev, next) {
      if (next == false) {
        Navigator.of(context).pushAndRemoveUntil(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => const AuthScreen(),
            transitionsBuilder: (context, animation, secondaryAnimation, child) => FadeTransition(opacity: animation, child: child),
            transitionDuration: const Duration(milliseconds: 300),
          ),
          (route) => false,
        );
      }
    });

    final authState = ref.watch(authProvider);
    final user = authState.currentUser;
    final store = authState.currentStore;
    final lockState = ref.watch(appLockProvider);

    if (lockState.isLocked) {
      return const AppLockScreen();
    }

    final List<Widget> pages = [
      BerandaTabView(
        store: store,
        user: user,
        onNavigateTab: _onSelectTab,
      ),
      const ProdukTabView(),
      const KasirTabView(),
      const LaporanTabView(),
      AkunTabView(store: store, user: user),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: context.isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: context.isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: context.surfaceColor,
        systemNavigationBarIconBrightness: context.isDark ? Brightness.light : Brightness.dark,
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) => _handlePopInvoked(didPop),
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          backgroundColor: context.scaffoldBg,
          body: SafeArea(
            bottom: false,
            child: AnimatedTabStack(
              currentIndex: _currentIndex,
              children: pages,
            ),
          ),
          floatingActionButton: _currentIndex == 0 ? const AiCopilotBubble() : null,
          bottomNavigationBar: CustomFloatingBottomNav(
            currentIndex: _currentIndex,
            onTap: _onSelectTab,
          ),
        ),
      ),
    );
  }
}
