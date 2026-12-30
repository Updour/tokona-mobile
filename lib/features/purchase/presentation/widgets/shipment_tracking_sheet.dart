import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/purchase/data/services/anteraja_captcha_service.dart';
import 'package:tokona/features/purchase/data/services/courier_config_service.dart';
import 'package:tokona/features/purchase/data/services/shipment_tracking_service.dart';
import 'package:tokona/features/purchase/domain/models/courier_config_model.dart';
import 'package:tokona/features/purchase/domain/models/shipment_tracking_result.dart';
import 'package:tokona/features/purchase/presentation/widgets/shipment_captcha_prompt.dart';
import 'package:tokona/features/purchase/presentation/widgets/shipment_proof_photo_card.dart';
import 'package:tokona/features/purchase/presentation/widgets/shipment_route_map_card.dart';
import 'package:tokona/features/purchase/presentation/widgets/shipment_timeline_tile.dart';
import 'package:tokona/features/purchase/presentation/widgets/shipment_tracking_header_card.dart';
import 'package:tokona/features/purchase/presentation/widgets/shipment_tracking_prompts.dart';
import 'package:tokona/features/purchase/presentation/widgets/shipment_tracking_toolbar.dart';

class ShipmentTrackingSheet extends ConsumerStatefulWidget {
  final String waybillNo, courier;
  final String? phoneSuffix, supplierName;
  final VoidCallback? onConfirmArrival;

  const ShipmentTrackingSheet({super.key, required this.waybillNo, this.courier = 'J&T Cargo', this.phoneSuffix, this.supplierName, this.onConfirmArrival});

  static Future<void> show(BuildContext context, {required String waybillNo, String courier = 'J&T Cargo', String? phoneSuffix, String? supplierName, VoidCallback? onConfirmArrival}) =>
      showModalBottomSheet(context: context, isScrollControlled: true, backgroundColor: Colors.transparent, builder: (_) => ShipmentTrackingSheet(waybillNo: waybillNo, courier: courier, phoneSuffix: phoneSuffix, supplierName: supplierName, onConfirmArrival: onConfirmArrival));

  @override
  ConsumerState<ShipmentTrackingSheet> createState() => _ShipmentTrackingSheetState();
}

class _ShipmentTrackingSheetState extends ConsumerState<ShipmentTrackingSheet> {
  bool _isLoading = true;
  bool _isLoadingCaptcha = false;
  bool _isSyncingCouriers = false;
  ShipmentTrackingResult? _result;
  List<CourierConfigModel> _couriers = CourierConfigModel.defaultConfigs;
  late CourierConfigModel _selectedConfig;
  CaptchaChallenge? _captcha;
  late final TextEditingController _phoneController;
  late final TextEditingController _captchaController;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController(text: widget.phoneSuffix ?? '');
    _captchaController = TextEditingController();
    _selectedConfig = CourierConfigService.resolveCourier(
      waybillNo: widget.waybillNo,
      configs: _couriers,
      preferredName: widget.courier,
    );
    _initAndFetch();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _captchaController.dispose();
    super.dispose();
  }

  Future<void> _initAndFetch() async {
    final configs = await CourierConfigService.getConfigs();
    final resolved = CourierConfigService.resolveCourier(
      waybillNo: widget.waybillNo,
      configs: configs,
      preferredName: widget.courier,
    );
    if (_phoneController.text.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('jnt_phone_${widget.waybillNo.trim()}');
      if (saved != null && saved.isNotEmpty) _phoneController.text = saved;
    }
    if (!mounted) return;
    setState(() {
      _couriers = configs;
      _selectedConfig = resolved;
    });
    if (resolved.requiresCaptcha) {
      await _handleCaptchaOrCache(resolved);
    } else {
      await _fetchTracking();
    }
    _syncCouriersInBackground();
  }

  Future<void> _syncCouriersInBackground({bool showToast = false}) async {
    if (_isSyncingCouriers) return;
    if (mounted) setState(() => _isSyncingCouriers = true);
    final updated = await CourierConfigService.syncFromCloud();
    if (!mounted) return;
    setState(() {
      _couriers = updated;
      _isSyncingCouriers = false;
      final stillExists = updated.where((c) => c.id == _selectedConfig.id);
      if (stillExists.isNotEmpty) _selectedConfig = stillExists.first;
    });
    if (showToast) {
      AppToast.showSuccess(context, 'Daftar kurir diperbarui (${updated.length} kurir)');
    }
  }

  Future<void> _handleCaptchaOrCache(CourierConfigModel cfg) async {
    final cached = await ShipmentTrackingService.getCachedResult(waybillNo: widget.waybillNo, courierId: cfg.id);
    if (!mounted) return;
    if (cached != null) {
      setState(() { _result = cached; _isLoading = false; });
    } else {
      await _loadCaptcha();
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadCaptcha() async {
    final template = _selectedConfig.captchaReloadUrlTemplate;
    if (template == null || template.isEmpty) return;
    setState(() => _isLoadingCaptcha = true);
    final challenge = await CaptchaService.fetchCaptchaImage(reloadUrlTemplate: template);
    if (!mounted) return;
    setState(() {
      _captcha = challenge;
      _captchaController.clear();
      _isLoadingCaptcha = false;
    });
  }

  Future<void> _fetchTracking({bool forceRefresh = false}) async {
    setState(() => _isLoading = true);
    final suffix = _phoneController.text.trim().isNotEmpty ? _phoneController.text.trim() : widget.phoneSuffix;
    if (_selectedConfig.requiresPhoneSuffix && suffix != null && suffix.length == 4) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('jnt_phone_${widget.waybillNo.trim()}', suffix);
    }

    final res = await ShipmentTrackingService.trackWaybill(
      waybillNo: widget.waybillNo,
      courier: _selectedConfig.name,
      configOverride: _selectedConfig,
      phoneSuffix: suffix,
      captchaId: _captcha?.captchaId,
      captchaAnswer: _captchaController.text.trim(),
      forceRefresh: forceRefresh,
    );

    if (!mounted) return;
    setState(() {
      _result = res;
      _isLoading = false;
    });
    if (!res.isSuccess && _selectedConfig.requiresCaptcha) {
      await _loadCaptcha();
    }
  }

  Future<void> _onSelectCourier(CourierConfigModel cfg) async {
    if (_selectedConfig.id == cfg.id) return;
    setState(() {
      _selectedConfig = cfg;
      _result = null;
      _captcha = null;
    });
    if (cfg.requiresCaptcha) {
      await _handleCaptchaOrCache(cfg);
    } else {
      await _fetchTracking();
    }
  }

  Future<void> _makeCall(String phone) async {
    final clean = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri.parse('tel:$clean');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      AppToast.showError(context, 'Tidak dapat membuka panggilan telepon');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF0F172A) : Colors.white;
    final mq = MediaQuery.of(context);
    final bottomInset = mq.viewInsets.bottom;
    final maxSheetHeight = (mq.size.height - bottomInset) * 0.90;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
            boxShadow: const [BoxShadow(color: Color(0x140F172A), blurRadius: 20, offset: Offset(0, -4))],
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          constraints: BoxConstraints(maxHeight: maxSheetHeight),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ShipmentTrackingToolbar(
                waybillNo: widget.waybillNo,
                couriers: _couriers,
                selectedConfig: _selectedConfig,
                isSyncingCouriers: _isSyncingCouriers,
                onSyncCouriers: () => _syncCouriersInBackground(showToast: true),
                onRefresh: _selectedConfig.requiresCaptcha ? () { setState(() => _result = null); _loadCaptcha(); } : () => _fetchTracking(forceRefresh: true),
                onClose: () => Navigator.of(context).pop(),
                onSelectCourier: _onSelectCourier,
              ),
              const SizedBox(height: 12),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  child: KeyedSubtree(
                    key: ValueKey('${_selectedConfig.id}-$_isLoading-${_result?.isSuccess}'),
                    child: _buildBody(),
                  ),
                ),
              ),
              if (_result != null && _result!.isDelivered && widget.onConfirmArrival != null) ...[
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () { Navigator.of(context).pop(); widget.onConfirmArrival?.call(); },
                  icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                  label: const Text('Barang Sudah Tiba? Tambah ke Stok Toko', style: TextStyle(fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    if (_result != null && _result!.isSuccess) return _buildTrackingContent(_result!);
    if (_selectedConfig.requiresCaptcha) {
      return ShipmentCaptchaPrompt(
        courierName: _selectedConfig.name, imageBytes: _captcha?.imageBytes, isLoadingImage: _isLoadingCaptcha,
        errorMessage: _result?.errorMessage, controller: _captchaController, onRefreshCaptcha: _loadCaptcha,
        onSubmit: () => _fetchTracking(forceRefresh: true),
      );
    }
    if (_selectedConfig.requiresPhoneSuffix) {
      return ShipmentPhoneSuffixPrompt(controller: _phoneController, onSubmit: () => _fetchTracking(forceRefresh: true));
    }
    return ShipmentTrackingErrorView(message: _result?.errorMessage ?? 'Data tracking belum tersedia di server kurir', onRetry: () => _fetchTracking(forceRefresh: true));
  }

  Widget _buildTrackingContent(ShipmentTrackingResult res) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final storeName = ref.watch(authProvider).currentStore?.name;
    return ListView(
      physics: const BouncingScrollPhysics(),
      children: [
        ShipmentTrackingHeaderCard(result: res, supplierName: widget.supplierName, storeName: storeName),
        ShipmentRouteMapCard(result: res),
        if (res.proofPhotos.isNotEmpty) ShipmentProofPhotoCard(proofPhotos: res.proofPhotos),
        const SizedBox(height: 18),
        Text(
          'RIWAYAT PERJALANAN PAKET (${res.timeline.length})',
          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: isDark ? const Color(0xFF94A3B8) : AppColors.textMuted, letterSpacing: 0.6),
        ),
        const SizedBox(height: 12),
        ...res.timeline.asMap().entries.map((entry) => ShipmentTimelineTile(point: entry.value, isFirst: entry.key == 0, isLast: entry.key == res.timeline.length - 1, index: entry.key, onCall: _makeCall)),
      ],
    );
  }
}
