import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/purchase/data/services/courier_config_service.dart';
import 'package:tokona/features/purchase/domain/models/courier_config_model.dart';
import 'package:tokona/features/purchase/presentation/widgets/courier_config_form_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/shipment_tracking_sheet.dart';

class CourierManagementSheet extends StatefulWidget {
  const CourierManagementSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CourierManagementSheet(),
    );
  }

  @override
  State<CourierManagementSheet> createState() => _CourierManagementSheetState();
}

class _CourierManagementSheetState extends State<CourierManagementSheet> {
  final _testWaybillCtrl = TextEditingController();
  List<CourierConfigModel> _couriers = [];
  String? _selectedTestCourier;
  bool _loading = true;
  bool _syncing = false;
  bool _advancedMode = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _testWaybillCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final list = await CourierConfigService.getConfigs(includeDisabled: true);
    if (!mounted) return;
    setState(() {
      _couriers = list;
      _selectedTestCourier ??= list.isNotEmpty ? list.first.name : null;
      _loading = false;
    });
  }

  Future<void> _syncCloud() async {
    setState(() => _syncing = true);
    await CourierConfigService.syncFromCloud();
    await _load();
    if (!mounted) return;
    setState(() => _syncing = false);
    AppToast.showSuccess(context, 'Daftar kurir berhasil diperbarui');
  }

  void _runTest({String? courierName}) {
    final waybill = _testWaybillCtrl.text.trim();
    if (waybill.isEmpty) {
      AppToast.showError(context, 'Masukkan nomor resi terlebih dahulu');
      return;
    }
    ShipmentTrackingSheet.show(
      context,
      waybillNo: waybill,
      courier: courierName ?? _selectedTestCourier ?? 'J&T Cargo',
    );
  }

  Future<void> _toggleEnabled(CourierConfigModel cfg, bool enabled) async {
    final updated = CourierConfigModel(
      id: cfg.id,
      name: cfg.name,
      prefixes: cfg.prefixes,
      urlTemplate: cfg.urlTemplate,
      method: cfg.method,
      contentType: cfg.contentType,
      headers: cfg.headers,
      bodyTemplate: cfg.bodyTemplate,
      requiresPhoneSuffix: cfg.requiresPhoneSuffix,
      requiresCaptcha: cfg.requiresCaptcha,
      captchaReloadUrlTemplate: cfg.captchaReloadUrlTemplate,
      responseFormat: cfg.responseFormat,
      mapping: cfg.mapping,
      enabled: enabled,
      sortOrder: cfg.sortOrder,
    );
    await CourierConfigService.upsertConfig(updated);
    await _load();
  }

  Future<void> _deleteCourier(CourierConfigModel cfg) async {
    await CourierConfigService.deleteConfig(cfg.id);
    await _load();
    if (mounted) AppToast.showSuccess(context, 'Kurir ${cfg.name} dihapus');
  }

  bool _isDefault(String id) => CourierConfigModel.defaultConfigs.any((c) => c.id == id);

  String _friendlyNote(CourierConfigModel cfg) {
    if (cfg.requiresCaptcha) return 'Saat lacak, cukup ketik kode captcha yang muncul';
    if (cfg.requiresPhoneSuffix) return 'Saat lacak, masukkan 4 digit terakhir no. HP penerima';
    return 'Siap lacak otomatis tanpa input tambahan';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final sheetBg = context.surfaceColor;
    final cardBg = context.subtleBg;
    final borderColor = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final textPrimary = context.textMain;
    final textMuted = context.textSub;
    final mq = MediaQuery.of(context);
    final bottomInset = mq.viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          height: (mq.size.height - bottomInset) * 0.88,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          decoration: BoxDecoration(color: sheetBg, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: borderColor, borderRadius: BorderRadius.circular(2)))),
              const SizedBox(height: 12),
              Row(children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(10)),
                  child: Icon(Icons.local_shipping_rounded, color: isDark ? const Color(0xFF2DD4BF) : AppColors.primary, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text('Kurir & Lacak Resi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: textPrimary))),
                IconButton(
                  icon: _syncing ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(Icons.sync_rounded, color: isDark ? const Color(0xFF2DD4BF) : AppColors.primary),
                  tooltip: 'Perbarui Kurir',
                  onPressed: _syncing ? null : _syncCloud,
                ),
                IconButton(icon: Icon(Icons.close_rounded, color: textMuted), onPressed: () => Navigator.of(context).pop()),
              ]),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: borderColor)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Cek Resi Cepat', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: textPrimary)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: _testWaybillCtrl,
                    decoration: InputDecoration(
                      hintText: 'Tempel nomor resi di sini...',
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    style: const TextStyle(fontSize: 12.5),
                    onSubmitted: (_) => _runTest(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _runTest,
                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                  child: const Text('Lacak', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : ListView.builder(
                    itemCount: _couriers.length,
                    itemBuilder: (_, idx) {
                      final cfg = _couriers[idx];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: borderColor)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(cfg.name, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: textPrimary)),
                                const SizedBox(height: 2),
                                Text(_friendlyNote(cfg), style: TextStyle(fontSize: 11.5, color: textMuted)),
                              ]),
                            ),
                            Switch(value: cfg.enabled, onChanged: (v) => _toggleEnabled(cfg, v)),
                          ]),
                          if (_advancedMode) ...[
                            const SizedBox(height: 6),
                            Wrap(spacing: 6, runSpacing: 4, children: [
                              _badge(cfg.method, const Color(0xFF0284C7)),
                              _badge(_isDefault(cfg.id) ? 'Default' : 'Custom', const Color(0xFF0F766E)),
                              if (cfg.prefixes.isNotEmpty) _badge('Prefix: ${cfg.prefixes.join(", ")}', const Color(0xFF64748B)),
                            ]),
                            const SizedBox(height: 4),
                            Text(cfg.urlTemplate, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: textMuted)),
                          ],
                          const SizedBox(height: 4),
                          Row(children: [
                            TextButton.icon(
                              onPressed: () => _runTest(courierName: cfg.name),
                              icon: const Icon(Icons.search_rounded, size: 16),
                              label: const Text('Cek Resi'),
                            ),
                            if (_advancedMode) ...[
                              TextButton.icon(
                                onPressed: () async {
                                  if (await CourierConfigFormSheet.show(context, existing: cfg)) _load();
                                },
                                icon: const Icon(Icons.edit_outlined, size: 16),
                                label: const Text('Edit'),
                              ),
                              if (!_isDefault(cfg.id))
                                TextButton.icon(
                                  onPressed: () => _deleteCourier(cfg),
                                  icon: const Icon(Icons.delete_outline_rounded, size: 16, color: Color(0xFFDC2626)),
                                  label: const Text('Hapus', style: TextStyle(color: Color(0xFFDC2626))),
                                ),
                            ],
                          ]),
                        ]),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 4),
          ElevatedButton.icon(
            onPressed: _advancedMode
                ? () async {
                    if (await CourierConfigFormSheet.show(context)) _load();
                  }
                : (_syncing ? null : _syncCloud),
            icon: Icon(_advancedMode ? Icons.add_rounded : Icons.cloud_download_outlined, size: 18),
            label: Text(_advancedMode ? 'Tambah Kurir Baru' : 'Perbarui Daftar Kurir', style: const TextStyle(fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          ),
          SwitchListTile(
            dense: true,
            contentPadding: EdgeInsets.zero,
            title: Text('Mode Lanjutan (Admin)', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: textMuted)),
            value: _advancedMode,
            onChanged: (v) => setState(() => _advancedMode = v),
          ),
        ],
      ),
        ),
      ),
    );
  }

  Widget _badge(String text, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(6)),
        child: Text(text, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color)),
      );
}
