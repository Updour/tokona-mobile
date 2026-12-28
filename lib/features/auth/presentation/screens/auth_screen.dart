import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_loading_overlay.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/core/widgets/coach_mark_overlay.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/auth/presentation/widgets/auth_header_widget.dart';
import 'package:tokona/features/auth/presentation/widgets/cashier_scan_invite_banner.dart';
import 'package:tokona/features/auth/presentation/widgets/login_form_widget.dart';
import 'package:tokona/features/auth/presentation/widgets/register_form_widget.dart';
import 'package:tokona/features/dashboard/presentation/screens/dashboard_screen.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> with SingleTickerProviderStateMixin {
  bool? _isRegisterModeOverride;
  final _loginFieldsKey = GlobalKey();
  final _loginSubmitKey = GlobalKey();
  final _regFieldsKey = GlobalKey();
  final _regSubmitKey = GlobalKey();
  final _cashierBannerKey = GlobalKey();
  late final AnimationController _entranceController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    _fadeAnimation = CurvedAnimation(parent: _entranceController, curve: Curves.easeOut);
    _slideAnimation = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(
      CurvedAnimation(parent: _entranceController, curve: Curves.easeOutCubic),
    );
    _entranceController.forward();
    Future.delayed(const Duration(milliseconds: 800), () {
      if (mounted) _startTour();
    });
  }

  void _startTour({bool force = false}) {
    final isReg = _isRegisterModeOverride ?? (!ref.read(authProvider).hasRegisteredStore);
    CoachMarkOverlay.show(
      context,
      tourId: isReg ? 'auth_register' : 'auth_login',
      force: force,
      steps: isReg
          ? [
              CoachMarkStep(targetKey: _regFieldsKey, title: '1. Isi Data Akun', description: 'Masukkan nama lengkap, no. HP/WA aktif, dan password minimal 6 karakter.', icon: Icons.person_add_outlined),
              CoachMarkStep(targetKey: _regSubmitKey, title: '2. Daftar & Mulai', description: 'Ketuk Daftar untuk langsung membuat tokomu dan masuk ke beranda.', icon: Icons.check_circle_outline_rounded),
              CoachMarkStep(targetKey: _cashierBannerKey, title: 'Atau Masuk sebagai Kasir', description: 'Jika kamu karyawan, ketuk di sini untuk scan QR undangan dari pemilik toko.', icon: Icons.qr_code_scanner_rounded),
            ]
          : [
              CoachMarkStep(targetKey: _loginFieldsKey, title: '1. Masukkan Akun', description: 'Isi username atau no. HP beserta password tokomu yang sudah terdaftar.', icon: Icons.login_rounded),
              CoachMarkStep(targetKey: _loginSubmitKey, title: '2. Masuk ke Toko', description: 'Ketuk Masuk untuk membuka kasir, stok, dan laporan tokomu.', icon: Icons.storefront_rounded),
              CoachMarkStep(targetKey: _cashierBannerKey, title: 'Login Karyawan / Kasir', description: 'Karyawan bisa langsung masuk dengan scan QR undangan tanpa ketik manual.', icon: Icons.qr_code_scanner_rounded),
            ],
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final authNotifier = ref.read(authProvider.notifier);

    ref.listen(authProvider, (previous, next) {
      if (next.errorMessage != null && next.errorMessage != previous?.errorMessage) {
        AppToast.showError(context, next.errorMessage!);
      }
      if (next.successMessage != null && next.successMessage != previous?.successMessage) {
        AppToast.showSuccess(context, next.successMessage!);
      }
    });

    ref.listen(authProvider.select((s) => s.isAuthenticated), (prev, next) async {
      if (next == true && prev != true) {
        await AppLoadingOverlay.show(
          context,
          title: 'Sebentar ya...',
          subtitle: 'Menyiapkan data tokomu',
          icon: Icons.storefront_rounded,
          duration: const Duration(milliseconds: 1800),
        );
        if (!context.mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) => const DashboardScreen(),
            transitionsBuilder: (context, animation, secondaryAnimation, child) => FadeTransition(opacity: animation, child: child),
            transitionDuration: const Duration(milliseconds: 350),
          ),
          (route) => false,
        );
      }
    });

    final bool isRegisterMode = _isRegisterModeOverride ?? (!authState.hasRegisteredStore);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: context.isDark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: context.surfaceColor,
        systemNavigationBarIconBrightness: context.isDark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: context.scaffoldBg,
        body: Stack(
          children: [
            _buildAmbientBackground(),
            SafeArea(
              child: Stack(
                children: [
                  GestureDetector(
                onTap: () => FocusScope.of(context).unfocus(),
                behavior: HitTestBehavior.translucent,
                child: LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight - 20, maxWidth: 480),
                      child: Center(
                        child: FadeTransition(
                          opacity: _fadeAnimation,
                          child: SlideTransition(
                            position: _slideAnimation,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const AuthHeaderWidget(),
                                const SizedBox(height: 14),
                                Container(
                                  decoration: BoxDecoration(
                                    color: context.isDark ? const Color(0xFF162033) : context.surfaceColor,
                                    borderRadius: BorderRadius.circular(26),
                                    boxShadow: [
                                      BoxShadow(color: Colors.black.withValues(alpha: context.isDark ? 0.35 : 0.08), blurRadius: 36, offset: const Offset(0, 14)),
                                      BoxShadow(color: context.primaryColor.withValues(alpha: context.isDark ? 0.16 : 0.10), blurRadius: 20, offset: const Offset(0, 6)),
                                    ],
                                  ),
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        isRegisterMode ? 'Daftar Akun' : 'Selamat Datang',
                                        style: TextStyle(
                                          fontSize: 19,
                                          fontWeight: FontWeight.w800,
                                          color: context.textMain,
                                          letterSpacing: -0.4,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        isRegisterMode ? 'Isi data singkat untuk mulai' : 'Masuk ke akun tokomu',
                                        style: TextStyle(fontSize: 12, color: context.textSub, fontWeight: FontWeight.w500),
                                      ),
                                      const SizedBox(height: 16),
                                      AnimatedCrossFade(
                                        firstChild: LoginFormWidget(
                                          isLoading: authState.isLoading,
                                          fieldsKey: _loginFieldsKey,
                                          submitButtonKey: _loginSubmitKey,
                                          onSubmit: (dto) => authNotifier.login(dto),
                                          onSwitchToRegister: () {
                                            HapticFeedback.selectionClick();
                                            setState(() => _isRegisterModeOverride = true);
                                          },
                                        ),
                                        secondChild: RegisterFormWidget(
                                          isLoading: authState.isLoading,
                                          fieldsKey: _regFieldsKey,
                                          submitButtonKey: _regSubmitKey,
                                          onSubmit: (dto) => authNotifier.registerStoreAndOwner(dto),
                                          onSwitchToLogin: () {
                                            HapticFeedback.selectionClick();
                                            setState(() => _isRegisterModeOverride = false);
                                          },
                                        ),
                                        crossFadeState: isRegisterMode ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                                        duration: const Duration(milliseconds: 260),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                CashierScanInviteBanner(key: _cashierBannerKey),
                                const SizedBox(height: 10),
                                _buildFooter(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
                  Positioned(
                    top: 6,
                    right: 10,
                    child: IconButton(
                      onPressed: () => _startTour(force: true),
                      tooltip: 'Panduan Layar',
                      icon: Icon(Icons.help_outline_rounded, size: 22, color: context.textSub),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmbientBackground() {
    return Positioned.fill(
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: context.isDark
                  ? [const Color(0xFF0B1120), const Color(0xFF111827)]
                  : [const Color(0xFFECFDF5), const Color(0xFFF8FAFC), const Color(0xFFEFF6FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              Positioned(top: -110, left: -90, child: _glowCircle(360, context.primaryColor, 0.18)),
              Positioned(bottom: -130, right: -90, child: _glowCircle(380, const Color(0xFF06B6D4), 0.14)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _glowCircle(double size, Color color, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color.withValues(alpha: alpha), Colors.transparent]),
      ),
    );
  }

  Widget _buildFooter() {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.verified_user_outlined, size: 13, color: Color(0xFF10B981)),
        SizedBox(width: 6),
        Text('Bisa dipakai offline • Data aman', style: TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8), fontWeight: FontWeight.w500)),
      ],
    );
  }
}
