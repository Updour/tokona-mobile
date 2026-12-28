import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/auth/presentation/screens/auth_screen.dart';
import 'package:tokona/features/customer/presentation/controllers/customer_controller.dart';
import 'package:tokona/features/dashboard/presentation/screens/dashboard_screen.dart';
import 'package:tokona/features/pos/presentation/controllers/sale_history_controller.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';
import 'package:tokona/features/settings/presentation/controllers/app_appearance_controller.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _textFade;
  late final Animation<Offset> _textSlide;

  late final AnimationController _ambientController;
  late final Animation<double> _glowPulse;

  Timer? _minTimer;
  bool _minDurationElapsed = false;
  bool _preloadStarted = false;
  bool _preloadDone = false;
  bool _hasNavigated = false;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );

    _logoScale = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutCubic),
    );
    _logoFade = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _entranceController, curve: const Interval(0.0, 0.55, curve: Curves.easeOut)),
    );

    _textFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.22, 0.92, curve: Curves.easeOut),
    );
    _textSlide = Tween<Offset>(begin: const Offset(0, 0.22), end: Offset.zero).animate(
      CurvedAnimation(parent: _entranceController, curve: const Interval(0.22, 1.0, curve: Curves.easeOutCubic)),
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _glowPulse = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _ambientController, curve: Curves.easeInOutSine),
    );

    _entranceController.forward();

    _minTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) {
        _minDurationElapsed = true;
        _checkAndNavigate();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeStartPreload();
    });
  }

  @override
  void dispose() {
    _minTimer?.cancel();
    _entranceController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  Future<void> _maybeStartPreload() async {
    final authState = ref.read(authProvider);
    if (_preloadStarted || !authState.isInitialized) return;
    final storeId = authState.currentStore?.id;
    if (!authState.isAuthenticated || storeId == null) {
      _preloadStarted = true;
      _preloadDone = true;
      return;
    }
    _preloadStarted = true;
    try {
      await ref.read(productListProvider.notifier).loadProducts(storeId).timeout(const Duration(milliseconds: 900));
      await Future.delayed(const Duration(milliseconds: 20));
      if (!mounted) return;
      await Future.wait([
        ref.read(reportControllerProvider.notifier).loadReport(storeId),
        ref.read(saleHistoryControllerProvider.notifier).loadSales(storeId),
        ref.read(customerListProvider.notifier).loadCustomers(storeId),
      ]).timeout(const Duration(milliseconds: 1200));
    } catch (_) {
      // Tetap lanjut ke beranda jika melewati batas timeout aman.
    } finally {
      if (mounted) {
        _preloadDone = true;
        _checkAndNavigate();
      }
    }
  }

  void _checkAndNavigate() {
    if (_hasNavigated) return;
    final authState = ref.read(authProvider);
    if (!authState.isInitialized || !_minDurationElapsed) return;
    if (authState.isAuthenticated && authState.currentStore?.id != null && !_preloadStarted) {
      _maybeStartPreload();
    }

    _hasNavigated = true;
    final targetScreen = authState.isAuthenticated
        ? DashboardScreen(preloaded: _preloadDone)
        : const AuthScreen();

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => targetScreen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(scale: Tween<double>(begin: 1.03, end: 1.0).animate(curved), child: child),
          );
        },
        transitionDuration: const Duration(milliseconds: 420),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authProvider, (previous, next) {
      if (next.isInitialized) {
        _maybeStartPreload();
        if (_minDurationElapsed) _checkAndNavigate();
      }
    });

    final appearance = ref.watch(appAppearanceProvider);
    final preset = appearance.colorPreset;
    final isDark = context.isDark;
    final size = MediaQuery.of(context).size;
    final logoSize = min(size.width * 0.36, 148.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: context.scaffoldBg,
        systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: context.scaffoldBg,
        body: Stack(
          children: [
            _buildAmbientBackdrop(preset, isDark),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FadeTransition(
                    opacity: _logoFade,
                    child: ScaleTransition(
                      scale: _logoScale,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AnimatedBuilder(
                            animation: _glowPulse,
                            builder: (context, _) => Transform.scale(
                              scale: _glowPulse.value,
                              child: Container(
                                width: logoSize * 1.28,
                                height: logoSize * 1.28,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [preset.primary.withValues(alpha: isDark ? 0.28 : 0.16), preset.primary.withValues(alpha: 0.0)],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          RepaintBoundary(
                            child: AnimatedBuilder(
                              animation: _ambientController,
                              builder: (context, child) => Transform.translate(offset: Offset(0, -8 * sin(_ambientController.value * pi)), child: child),
                              child: Image.asset(
                                'assets/images/splash_screen.png', fit: BoxFit.contain, width: logoSize, height: logoSize,
                                errorBuilder: (_, _, _) => Icon(Icons.storefront_rounded, size: logoSize * 0.6, color: preset.primary),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SlideTransition(
                    position: _textSlide,
                    child: FadeTransition(
                      opacity: _textFade,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ShaderMask(
                            shaderCallback: (bounds) => preset.gradient.createShader(bounds),
                            child: const Text('TOKONA', style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: 4.0, color: Colors.white)),
                          ),
                          const SizedBox(height: 6),
                          Text('Smart Retail & Point of Sale', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.textSub, letterSpacing: 0.5)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 28,
              left: 0,
              right: 0,
              child: SafeArea(
                child: FadeTransition(
                  opacity: _textFade,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildSleekProgressBar(preset, isDark),
                      const SizedBox(height: 12),
                      Text('Menyiapkan toko...', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: context.textSub.withValues(alpha: 0.8))),
                      const SizedBox(height: 4),
                      Text('Tokona POS Retail • v1.0.0', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500, color: context.textSub.withValues(alpha: 0.5), letterSpacing: 0.4)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmbientBackdrop(AppColorPreset preset, bool isDark) => Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0.0, -0.25),
              radius: 1.1,
              colors: [preset.primary.withValues(alpha: isDark ? 0.14 : 0.07), context.scaffoldBg],
            ),
          ),
        ),
      );

  Widget _buildSleekProgressBar(AppColorPreset preset, bool isDark) => ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: Container(
          width: 116,
          height: 3.5,
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
          child: AnimatedBuilder(
            animation: _ambientController,
            builder: (context, _) => Align(
              alignment: Alignment(-1.4 + (_ambientController.value * 2.8), 0),
              child: Container(width: 48, height: 3.5, decoration: BoxDecoration(gradient: preset.gradient, borderRadius: BorderRadius.circular(99))),
            ),
          ),
        ),
      );
}
