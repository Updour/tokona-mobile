import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/purchase/data/services/courier_config_service.dart';
import 'package:tokona/features/purchase/domain/models/courier_config_model.dart';

class CourierConfigFormSheet extends StatefulWidget {
  final CourierConfigModel? existing;

  const CourierConfigFormSheet({super.key, this.existing});

  static Future<bool> show(BuildContext context, {CourierConfigModel? existing}) async {
    final res = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CourierConfigFormSheet(existing: existing),
    );
    return res == true;
  }

  @override
  State<CourierConfigFormSheet> createState() => _CourierConfigFormSheetState();
}

class _CourierConfigFormSheetState extends State<CourierConfigFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _prefixesCtrl;
  late final TextEditingController _urlCtrl;
  late final TextEditingController _bodyCtrl;
  late final TextEditingController _headersCtrl;
  late final TextEditingController _captchaUrlCtrl;
  late final TextEditingController _mappingCtrl;
  late String _method;
  late String _contentType;
  late String _responseFormat;
  late bool _requiresPhone;
  late bool _requiresCaptcha;
  late bool _enabled;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _prefixesCtrl = TextEditingController(text: e?.prefixes.join(', ') ?? '');
    _urlCtrl = TextEditingController(text: e?.urlTemplate ?? '');
    _bodyCtrl = TextEditingController(text: e?.bodyTemplate ?? '');
    _headersCtrl = TextEditingController(
      text: e != null && e.headers.isNotEmpty ? jsonEncode(e.headers) : '{"Accept":"application/json"}',
    );
    _captchaUrlCtrl = TextEditingController(text: e?.captchaReloadUrlTemplate ?? '');
    _mappingCtrl = TextEditingController(
      text: e?.mapping != null ? jsonEncode(e!.mapping!.toJson()) : '',
    );
    _method = e?.method ?? 'GET';
    _contentType = e?.contentType ?? 'json';
    _responseFormat = e?.responseFormat ?? 'generic';
    _requiresPhone = e?.requiresPhoneSuffix ?? false;
    _requiresCaptcha = e?.requiresCaptcha ?? false;
    _enabled = e?.enabled ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _prefixesCtrl.dispose();
    _urlCtrl.dispose();
    _bodyCtrl.dispose();
    _headersCtrl.dispose();
    _captchaUrlCtrl.dispose();
    _mappingCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    Map<String, String> headers = {};
    final rawHeaders = _headersCtrl.text.trim();
    if (rawHeaders.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawHeaders) as Map<String, dynamic>;
        headers = decoded.map((k, v) => MapEntry(k, v.toString()));
      } catch (_) {
        AppToast.showError(context, 'Format JSON Headers tidak valid');
        return;
      }
    }

    CourierResponseMapping? mapping;
    final rawMapping = _mappingCtrl.text.trim();
    if (_responseFormat == 'generic' && rawMapping.isNotEmpty) {
      try {
        mapping = CourierResponseMapping.fromJson(jsonDecode(rawMapping) as Map<String, dynamic>);
      } catch (_) {
        AppToast.showError(context, 'Format JSON Mapping tidak valid');
        return;
      }
    }

    final name = _nameCtrl.text.trim();
    final id = widget.existing?.id ?? name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    final prefixes = _prefixesCtrl.text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final cfg = CourierConfigModel(
      id: id,
      name: name,
      prefixes: prefixes,
      urlTemplate: _urlCtrl.text.trim(),
      method: _method,
      contentType: _contentType,
      headers: headers,
      bodyTemplate: _bodyCtrl.text.trim().isEmpty ? null : _bodyCtrl.text.trim(),
      requiresPhoneSuffix: _requiresPhone,
      requiresCaptcha: _requiresCaptcha,
      captchaReloadUrlTemplate: _captchaUrlCtrl.text.trim().isEmpty ? null : _captchaUrlCtrl.text.trim(),
      responseFormat: _responseFormat,
      mapping: mapping,
      enabled: _enabled,
      sortOrder: widget.existing?.sortOrder ?? 99,
    );

    setState(() => _saving = true);
    final synced = await CourierConfigService.upsertConfig(cfg);
    if (!mounted) return;
    setState(() => _saving = false);
    AppToast.showSuccess(
      context,
      synced ? 'Kurir $name disimpan & disinkronkan' : 'Kurir $name disimpan lokal',
    );
    Navigator.of(context).pop(true);
  }

  void _applyTemplate({required bool isPost}) {
    setState(() {
      _method = isPost ? 'POST' : 'GET';
      _contentType = 'json';
      _responseFormat = 'generic';
      _urlCtrl.text = isPost
          ? 'https://api.contohkurir.co.id/v1/tracking'
          : 'https://api.contohkurir.co.id/v1/tracking?resi={waybill}';
      _bodyCtrl.text = isPost ? '{"waybill":"{waybill}"}' : '';
      _headersCtrl.text = isPost
          ? '{"Accept":"application/json","Content-Type":"application/json"}'
          : '{"Accept":"application/json"}';
      _mappingCtrl.text =
          '{"timeline_path":"data.history","time_path":"date","status_path":"status","desc_path":"description"}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0F172A) : Colors.white;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: Text(widget.existing == null ? 'Tambah Kurir Baru' : 'Edit Kurir: ${widget.existing!.name}', style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: isDark ? Colors.white : AppColors.textPrimary))),
              IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.of(context).pop(false)),
            ]),
            const Divider(height: 12),
            Expanded(
              child: ListView(
                children: [
                  if (widget.existing == null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Wrap(spacing: 8, children: [
                        ActionChip(
                          label: const Text('Template GET JSON', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                          onPressed: () => _applyTemplate(isPost: false),
                        ),
                        ActionChip(
                          label: const Text('Template POST JSON', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                          onPressed: () => _applyTemplate(isPost: true),
                        ),
                      ]),
                    ),
                  _field(_nameCtrl, 'Nama Kurir', 'Contoh: Anteraja', required: true),
                  _field(_prefixesCtrl, 'Prefix Resi (pisah koma)', 'Contoh: 1100, 1000'),
                  _field(_urlCtrl, 'URL Endpoint Template', 'Pakai {waybill}, {phone}, {captchaId}, {captchaAnswer}', required: true, maxLines: 2),
                  Row(children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _method,
                        decoration: _deco('Method'),
                        items: const [DropdownMenuItem(value: 'GET', child: Text('GET')), DropdownMenuItem(value: 'POST', child: Text('POST'))],
                        onChanged: (v) => setState(() => _method = v ?? 'GET'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _contentType,
                        decoration: _deco('Body Type'),
                        items: const [DropdownMenuItem(value: 'json', child: Text('JSON')), DropdownMenuItem(value: 'form', child: Text('Form'))],
                        onChanged: (v) => setState(() => _contentType = v ?? 'json'),
                      ),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _responseFormat,
                    decoration: _deco('Parser Response'),
                    items: const [
                      DropdownMenuItem(value: 'jt_cargo', child: Text('J&T Cargo')),
                      DropdownMenuItem(value: 'jt_express', child: Text('J&T Express')),
                      DropdownMenuItem(value: 'spx', child: Text('SPX Express')),
                      DropdownMenuItem(value: 'anteraja', child: Text('Anteraja')),
                      DropdownMenuItem(value: 'generic', child: Text('Generic JSON Mapping')),
                    ],
                    onChanged: (v) => setState(() => _responseFormat = v ?? 'generic'),
                  ),
                  const SizedBox(height: 10),
                  if (_method == 'POST')
                    _field(_bodyCtrl, 'Body Template (opsional)', '{"waybillNo":"{waybill}"}', maxLines: 2),
                  _field(_headersCtrl, 'Headers (JSON)', '{"Accept":"application/json"}', maxLines: 2),
                  if (_responseFormat == 'generic')
                    _field(
                      _mappingCtrl,
                      'Mapping JSON (opsional)',
                      '{"timeline_path":"data","time_path":"date","status_path":"status","desc_path":"desc"}',
                      maxLines: 3,
                    ),
                  SwitchListTile(dense: true, contentPadding: EdgeInsets.zero, title: const Text('Butuh 4 digit terakhir no. HP penerima', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)), value: _requiresPhone, onChanged: (v) => setState(() => _requiresPhone = v)),
                  SwitchListTile(dense: true, contentPadding: EdgeInsets.zero, title: const Text('Butuh captcha manual dari user', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)), value: _requiresCaptcha, onChanged: (v) => setState(() => _requiresCaptcha = v)),
                  if (_requiresCaptcha) _field(_captchaUrlCtrl, 'URL Reload Captcha', 'https://anteraja.id/api/api/reloadCaptchaImg/{captchaId}'),
                  SwitchListTile(dense: true, contentPadding: EdgeInsets.zero, title: const Text('Kurir Aktif', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)), value: _enabled, onChanged: (v) => setState(() => _enabled = v)),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _saving ? null : _save,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: Text(_saving ? 'Menyimpan...' : 'Simpan Pengaturan Kurir', style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label, String hint, {bool required = false, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        controller: ctrl,
        maxLines: maxLines,
        decoration: _deco(label, hint: hint),
        style: const TextStyle(fontSize: 12.5),
        validator: required ? (v) => (v == null || v.trim().isEmpty) ? '$label wajib diisi' : null : null,
      ),
    );
  }

  InputDecoration _deco(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      );
}
