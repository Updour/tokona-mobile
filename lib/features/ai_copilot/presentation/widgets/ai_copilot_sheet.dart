import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:tokona/core/database/app_database.dart';
import 'package:tokona/features/ai_copilot/data/services/ai_copilot_proof_service.dart';
import 'package:tokona/features/ai_copilot/data/services/ai_copilot_report_service.dart';
import 'package:tokona/features/ai_copilot/data/services/ai_copilot_store_qa_service.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/features/ai_copilot/data/services/ai_copilot_general_actions.dart';
import 'package:tokona/features/ai_copilot/data/services/ai_copilot_history_store.dart';
import 'package:tokona/features/ai_copilot/data/services/ai_copilot_parser.dart';
import 'package:tokona/features/report/presentation/controllers/accounting_settings_controller.dart';
import 'package:tokona/features/settings/presentation/controllers/ai_assistant_settings_controller.dart';
import 'package:tokona/features/ai_copilot/presentation/widgets/ai_copilot_bubble_card.dart';
import 'package:tokona/features/ai_copilot/presentation/widgets/ai_copilot_mention_panel.dart';
import 'package:tokona/features/ai_copilot/presentation/widgets/ai_copilot_thinking_bubble.dart';
import 'package:tokona/features/ai_copilot/presentation/widgets/ai_copilot_proof_card.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/customer/domain/models/customer_model.dart';
import 'package:tokona/features/customer/presentation/controllers/customer_controller.dart';
import 'package:tokona/features/customer/presentation/widgets/ai_kasbon_wa_draft_sheet.dart';
import 'package:tokona/features/payment/presentation/controllers/payment_account_controller.dart';
import 'package:tokona/features/pos/data/repositories/sale_repository.dart';
import 'package:tokona/features/purchase/presentation/widgets/ai_restock_draft_sheet.dart';
import 'package:tokona/features/purchase/presentation/widgets/refund_monitor_sheet.dart';
import 'package:tokona/features/report/presentation/widgets/report_ai_executive_sheet.dart';
import 'package:tokona/features/pos/domain/dtos/create_sale_dto.dart';
import 'package:tokona/features/pos/domain/dtos/create_sale_item_dto.dart';
import 'package:tokona/features/product/domain/models/product_model.dart';
import 'package:tokona/features/product/presentation/controllers/product_controller.dart';
import 'package:tokona/features/report/data/daos/store_expense_dao.dart';
import 'package:tokona/features/report/data/services/accounting_auto_alert_service.dart';
import 'package:tokona/features/report/presentation/controllers/report_controller.dart';
import 'package:tokona/features/settings/data/daos/tokona_ai_dao.dart';

class AiCopilotSheet extends ConsumerStatefulWidget {
  const AiCopilotSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const AiCopilotSheet(),
      );

  @override
  ConsumerState<AiCopilotSheet> createState() => _AiCopilotSheetState();
}

class _AiCopilotSheetState extends ConsumerState<AiCopilotSheet> {
  final _ctrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  bool _showSearch = false;
  String _searchQuery = '';
  final _messages = <CopilotMsg>[];
  ProductModel? _pickedProduct;
  CustomerModel? _pickedCustomer;
  String? _mentionMode; // '@' | '#'
  String _mentionQuery = '';
  String _persona = 'general'; // 'general' | 'kasir' | 'laporan' | 'curhat'
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _ctrl.addListener(_onTextChanged);
    AiCopilotHistoryStore.load().then((saved) {
      if (mounted && saved.isNotEmpty) {
        setState(() {
          _messages
            ..clear()
            ..addAll(saved);
        });
        _scrollToBottom();
      }
    });
  }

  @override
  void dispose() {
    _ctrl.removeListener(_onTextChanged);
    _ctrl.dispose();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _onTextChanged() {
    final text = _ctrl.text;
    final cursor = _ctrl.selection.baseOffset;
    if (cursor <= 0 || cursor > text.length) {
      if (_mentionMode != null) setState(() => _mentionMode = null);
      return;
    }
    final before = text.substring(0, cursor);
    final match = RegExp(r'([@#])([^\s@#]*)$').firstMatch(before);
    if (match != null) {
      setState(() {
        _mentionMode = match.group(1);
        _mentionQuery = (match.group(2) ?? '').toLowerCase();
      });
    } else if (_mentionMode != null) {
      setState(() => _mentionMode = null);
    }
  }

  void _insertProduct(ProductModel p) {
    final replaced = _ctrl.text.replaceFirst(RegExp(r'@[^\s@#]*$'), '@${p.name.replaceAll(' ', '_')} ');
    setState(() {
      _pickedProduct = p;
      _mentionMode = null;
      _ctrl.text = replaced;
      _ctrl.selection = TextSelection.collapsed(offset: replaced.length);
    });
  }

  void _insertCustomer(CustomerModel c) {
    final replaced = _ctrl.text.replaceFirst(RegExp(r'#[^\s@#]*$'), '#${c.name.replaceAll(' ', '_')} ');
    setState(() {
      _pickedCustomer = c;
      _mentionMode = null;
      _ctrl.text = replaced;
      _ctrl.selection = TextSelection.collapsed(offset: replaced.length);
    });
  }

  void _triggerMention(String sym) {
    final next = _ctrl.text.isEmpty || _ctrl.text.endsWith(' ') ? '${_ctrl.text}$sym' : '${_ctrl.text} $sym';
    _ctrl.text = next;
    _ctrl.selection = TextSelection.collapsed(offset: next.length);
    setState(() {
      _mentionMode = sym;
      _mentionQuery = '';
    });
  }

  Future<void> _send(String raw) async {
    final text = raw.trim();
    if (text.isEmpty || _busy) return;
    final store = ref.read(authProvider).currentStore;
    if (store == null) return;
    final products = ref.read(productListProvider).products;
    final customers = ref.read(customerListProvider).customers;
    final pPicked = _pickedProduct;
    final cPicked = _pickedCustomer;

    if (text.toLowerCase().startsWith('tagih') && cPicked != null) {
      _ctrl.clear();
      setState(() => _pickedCustomer = null);
      unawaited(AiKasbonWaDraftSheet.show(context, customerName: cPicked.name, customerPhone: cPicked.phone, unpaidAmount: cPicked.receivableBalance));
      return;
    }

    setState(() {
      _messages.add(CopilotMsg(isUser: true, text: text));
      _ctrl.clear();
      _pickedProduct = null;
      _pickedCustomer = null;
      _mentionMode = null;
      _busy = true;
    });
    _scrollToBottom();

    final low = text.toLowerCase();
    if (low == 'buka retur' || low == 'lihat retur' || low == 'monitor retur') {
      setState(() {
        _messages.add(CopilotMsg(isUser: false, text: 'Membuka Monitor Retur & Dana Tertahan...'));
        _busy = false;
      });
      if (mounted) RefundMonitorSheet.show(context);
      return;
    }

    final generalAct = AiCopilotGeneralActions.parse(text);
    if (generalAct != null) {
      setState(() {
        _messages.add(CopilotMsg(isUser: false, text: 'Siap menjalankan perubahan pengaturan. Konfirmasi dulu:', action: generalAct));
        _busy = false;
      });
      return;
    }

    CopilotParseResult? parsed;
    if (_persona != 'curhat') {
      parsed = AiCopilotParser.parseOffline(input: text, products: products, customers: customers, pickedProduct: pPicked, pickedCustomer: cPicked);
    }
    parsed ??= await _tryStoreQaOrGemini(text, store.id, store.name, products, customers);

    String replyText = parsed.message;
    if (parsed.kind == 'report_query' || parsed.kind == 'report_stock' || parsed.kind == 'report_kasbon') {
      final db = await AppDatabase.instance.database;
      if (parsed.kind == 'report_query') {
        replyText = await AiCopilotReportService.buildReply(db, storeId: store.id, query: text);
      } else {
        final b = await const TokonaAiDao().getDailyBriefing(db, storeId: store.id);
        replyText = parsed.kind == 'report_stock'
            ? 'Ada ${b.criticalRestockCount} produk kritis / bakal habis dalam 7 hari.'
            : 'Ada ${b.overdueKasbonCount} transaksi kasbon yang melewati jatuh tempo.';
      }
    }

    if (!mounted) return;
    setState(() {
      _messages.add(CopilotMsg(
        isUser: false,
        text: replyText,
        sale: parsed!.saleDraft,
        expense: parsed.expenseDraft,
        providerUsed: parsed.providerUsed,
        retryQuery: parsed.providerUsed != null ? text : null,
      ));
      _busy = false;
    });
    _scrollToBottom();
    unawaited(AiCopilotHistoryStore.save(_messages));
  }

  Future<CopilotParseResult> _tryStoreQaOrGemini(
    String text,
    String storeId,
    String storeName,
    List<ProductModel> products,
    List<CustomerModel> customers,
  ) async {
    final db = await AppDatabase.instance.database;
    final qa = await AiCopilotStoreQaService.tryAnswer(
      db,
      storeId: storeId,
      query: text,
      products: products,
      customers: customers,
      aiSettings: ref.read(aiAssistantSettingsProvider),
    );
    if (qa != null) return CopilotParseResult(kind: 'text', message: qa);
    final snapshot = await AiCopilotReportService.buildFullStoreSnapshot(db, storeId: storeId, products: products, customers: customers);
    final recent = _messages.reversed.skip(1).take(4).toList().reversed.map((m) => '${m.isUser ? "User" : "AI"}: ${m.text}').join('\n');
    final enriched = '$snapshot\n${recent.isNotEmpty ? "Riwayat chat terakhir:\n$recent\n" : ""}Pertanyaan user: $text';
    return AiCopilotParser.askGeminiFallback(input: enriched, storeName: storeName, persona: _persona);
  }

  Future<void> _confirmSale(CopilotMsg msg) async {
    final d = msg.sale;
    final auth = ref.read(authProvider);
    final store = auth.currentStore;
    final user = auth.currentUser;
    if (d == null || store == null || user == null) return;
    if (d.totalBaseQty > d.product.stockBase) {
      AppToast.showError(context, 'Stok ${d.product.name} kurang (sisa ${d.product.stockBase.toStringAsFixed(0)} ${d.product.baseUnit})');
      return;
    }
    try {
      final dto = CreateSaleDto(
        storeId: store.id,
        userId: user.id,
        customerId: d.customer?.id,
        customerName: d.customer?.name,
        customerPhone: d.customer?.phone,
        cashPaid: d.paymentMethod == 'KASBON' ? 0 : d.total,
        paymentMethod: d.paymentMethod,
        items: [CreateSaleItemDto(productId: d.product.id, unitId: d.unit?.id, unitName: d.unitName, quantity: d.qty, conversionFactor: d.conversionFactor, sellingPrice: d.unitPrice, costPrice: d.product.baseCostPrice)],
      );
      final sale = await ref.read(saleRepositoryProvider).recordSale(dto);
      await ref.read(productListProvider.notifier).loadProducts(store.id);
      unawaited(ref.read(reportControllerProvider.notifier).loadReport(store.id));
      await ref.read(paymentAccountListProvider.notifier).loadAccounts(store.id);
      unawaited(AccountingAutoAlertService.checkAndNotify(store.id));
      if (!mounted) return;
      setState(() {
        msg.done = true;
        _messages.add(CopilotMsg(isUser: false, text: 'Berhasil! Nota #${sale.invoiceNumber} (${CurrencyFormatter.format(sale.finalAmount)}) sudah tersimpan.'));
      });
    } catch (e) {
      if (mounted) AppToast.showError(context, e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _pickProofPhoto() async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null) return;
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;
    final pending = await AiCopilotProofService.loadPending(storeId);
    if (!mounted) return;
    setState(() => _messages.add(CopilotMsg(isUser: false, text: 'Bukti foto diterima. Pilih tagihan untuk dilunasi & simpan bukti:', imagePath: picked.path, pendingInvoices: pending)));
  }

  Future<void> _markTransferPaid(CopilotMsg msg, PendingTransferInvoice inv) async {
    final storeId = ref.read(authProvider).currentStore?.id;
    if (storeId == null || msg.imagePath == null) return;
    await AiCopilotProofService.markPaidWithProof(saleId: inv.id, amount: inv.amount, imagePath: msg.imagePath!);
    unawaited(ref.read(reportControllerProvider.notifier).loadReport(storeId));
    await ref.read(paymentAccountListProvider.notifier).loadAccounts(storeId);
    if (!mounted) return;
    setState(() {
      msg.done = true;
      _messages.add(CopilotMsg(isUser: false, text: 'Lunas! Nota ${inv.invoiceNumber} (${CurrencyFormatter.format(inv.amount)}) sudah lunas dan bukti transfer tersimpan.'));
    });
  }

  Future<void> _confirmAction(CopilotMsg msg) async {
    final act = msg.action;
    final storeId = ref.read(authProvider).currentStore?.id;
    if (act == null) return;
    String doneText;
    if (act.kind == 'set_api_key') {
      doneText = await AiCopilotGeneralActions.executeApiKey(act.stringValue);
    } else if (act.kind == 'replace_api_key') {
      doneText = await AiCopilotGeneralActions.executeApiKey(act.stringValue, replace: true);
    } else if (act.kind == 'clean_old_keys') {
      doneText = await AiCopilotGeneralActions.executeCleanOldKeys();
    } else if (act.kind == 'rename_store' && storeId != null) {
      doneText = await AiCopilotGeneralActions.executeRenameStore(storeId: storeId, newName: act.stringValue);
    } else if (act.kind == 'set_margin') {
      await ref.read(aiAssistantSettingsProvider.notifier).update((c) => c.copyWith(targetMarginPct: act.numberValue));
      doneText = 'Target margin diubah ke ${act.numberValue.toStringAsFixed(0)}%.';
    } else {
      await ref.read(accountingSettingsProvider.notifier).update((c) => c.copyWith(showTax: true, taxRatePct: act.numberValue));
      doneText = 'Tarif pajak UMKM diubah ke ${act.numberValue}%.';
    }
    if (!mounted) return;
    setState(() {
      msg.done = true;
      _messages.add(CopilotMsg(isUser: false, text: doneText));
    });
  }

  Future<void> _confirmExpense(CopilotMsg msg) async {
    final e = msg.expense;
    final storeId = ref.read(authProvider).currentStore?.id;
    if (e == null || storeId == null) return;
    final db = await AppDatabase.instance.database;
    await const StoreExpenseDao().insert(db, storeId: storeId, title: e.title, category: 'Operasional', amount: e.amount);
    if (!mounted) return;
    setState(() {
      msg.done = true;
      _messages.add(CopilotMsg(isUser: false, text: 'Biaya "${e.title}" sebesar ${CurrencyFormatter.format(e.amount)} sudah dicatat.'));
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white12 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final products = ref.watch(productListProvider).products.where((p) => _mentionQuery.isEmpty || p.name.toLowerCase().contains(_mentionQuery)).take(5).toList();
    final customers = ref.watch(customerListProvider).customers.where((c) => _mentionQuery.isEmpty || c.name.toLowerCase().contains(_mentionQuery)).take(5).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Container(
          constraints: BoxConstraints(maxHeight: (MediaQuery.of(context).size.height - bottomInset) * 0.86),
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
          child: Column(children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: border, borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 10),
            Row(children: [
              Container(padding: const EdgeInsets.all(7), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF0D9488), Color(0xFF6366F1)]), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 17)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Asisten Tokona', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis),
                Text('Kasir, Laporan & Pengaturan', style: TextStyle(fontSize: 10, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
              ])),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert_rounded, size: 20, color: context.textSub),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                color: context.surfaceColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                onSelected: (v) async {
                  if (v == 'search') {
                    setState(() {
                      _showSearch = !_showSearch;
                      if (!_showSearch) {
                        _searchCtrl.clear();
                        _searchQuery = '';
                      }
                    });
                  } else if (v == 'export') {
                    if (_messages.isNotEmpty) await _exportChat();
                  } else if (v == 'guide') {
                    _showGuideDialog(context);
                  } else if (v == 'clear') {
                    await AiCopilotHistoryStore.clear();
                    if (!mounted) return;
                    setState(() {
                      _messages.clear();
                      _searchCtrl.clear();
                      _searchQuery = '';
                      _showSearch = false;
                    });
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'search', child: Row(children: [Icon(Icons.search_rounded, size: 17, color: context.textMain), const SizedBox(width: 8), Text(_showSearch ? 'Tutup Pencarian' : 'Cari Chat', style: TextStyle(fontSize: 12.5, color: context.textMain))])),
                  PopupMenuItem(value: 'export', child: Row(children: [Icon(Icons.ios_share_rounded, size: 17, color: context.textMain), const SizedBox(width: 8), Text('Export Chat', style: TextStyle(fontSize: 12.5, color: context.textMain))])),
                  PopupMenuItem(value: 'guide', child: Row(children: [Icon(Icons.help_outline_rounded, size: 17, color: context.textMain), const SizedBox(width: 8), Text('Panduan Perintah', style: TextStyle(fontSize: 12.5, color: context.textMain))])),
                  const PopupMenuItem(value: 'clear', child: Row(children: [Icon(Icons.delete_outline_rounded, size: 17, color: AppColors.error), SizedBox(width: 8), Text('Bersihkan Riwayat', style: TextStyle(fontSize: 12.5, color: AppColors.error))])),
                ],
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close_rounded, size: 20, color: context.textSub),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              ),
            ]),
            if (_showSearch) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border)),
                child: Row(children: [
                  Icon(Icons.search_rounded, size: 17, color: context.textSub),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      autofocus: true,
                      style: TextStyle(fontSize: 12.5, color: context.textMain),
                      onChanged: (v) => setState(() => _searchQuery = v.trim().toLowerCase()),
                      decoration: InputDecoration(hintText: 'Cari pesan di riwayat...', hintStyle: TextStyle(fontSize: 12, color: context.textSub), border: InputBorder.none, isDense: true, contentPadding: const EdgeInsets.symmetric(vertical: 8)),
                    ),
                  ),
                  if (_searchQuery.isNotEmpty)
                    InkWell(onTap: () => setState(() { _searchCtrl.clear(); _searchQuery = ''; }), child: Icon(Icons.close_rounded, size: 15, color: context.textSub)),
                ]),
              ),
            ],
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (final p in [('general', 'General'), ('kasir', 'Kasir'), ('laporan', 'Laporan')]) ...[
                    _toolChip(p.$2, _persona == p.$1 ? accent : context.textSub, () => setState(() => _persona = p.$1)),
                    const SizedBox(width: 6),
                  ],
                  _toolChip('Analisa Bisnis', const Color(0xFF818CF8), () => ReportAiExecutiveSheet.show(context)),
                  const SizedBox(width: 6),
                  _toolChip('Draft Restok', const Color(0xFFF59E0B), () => AiRestockDraftSheet.show(context)),
                ]),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: _messages.isEmpty
                    ? _buildModernEmptyState(context, accent, border)
                    : Builder(builder: (context) {
                        final visible = _searchQuery.isEmpty
                            ? _messages
                            : _messages.where((m) => m.text.toLowerCase().contains(_searchQuery)).toList();
                        if (visible.isEmpty) {
                          return Center(child: Text('Tidak ada pesan yang cocok.', style: TextStyle(fontSize: 12, color: context.textSub)));
                        }
                        return ListView.builder(
                          controller: _scrollCtrl,
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          itemCount: visible.length + (_busy ? 1 : 0),
                          itemBuilder: (context, i) {
                            if (_busy && i == visible.length) return const AiCopilotThinkingBubble();
                            final m = visible[i];
                            return AiCopilotBubbleCard(
                              message: m,
                              accent: accent,
                              border: border,
                              onDismiss: () => setState(() => m.done = true),
                              onConfirmSale: () => _confirmSale(m),
                              onConfirmExpense: () => _confirmExpense(m),
                              onConfirmAction: () => _confirmAction(m),
                              onMarkTransferPaid: (inv) => _markTransferPaid(m, inv),
                              onRetry: (q) => _send(q),
                              onEditMessage: (txt) {
                                _ctrl.text = txt;
                                _ctrl.selection = TextSelection.collapsed(offset: txt.length);
                              },
                              onResendMessage: (txt) => _send(txt),
                            );
                          },
                        );
                      }),
              ),
              if (_mentionMode != null) AiCopilotMentionPanel(mode: _mentionMode!, products: products, customers: customers, onPickProduct: _insertProduct, onPickCustomer: _insertCustomer, onClose: () => setState(() => _mentionMode = null)),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(children: [
                  _toolChip('@ Produk', accent, () => _triggerMention('@')),
                  const SizedBox(width: 5),
                  _toolChip('# Pelanggan', const Color(0xFFA78BFA), () => _triggerMention('#')),
                  const SizedBox(width: 5),
                  _toolChip('Omset', context.textSub, () => _send('omset hari ini')),
                  const SizedBox(width: 5),
                  _toolChip('Stok', context.textSub, () => _send('stok kritis')),
                ]),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(3, 2, 4, 2),
                decoration: BoxDecoration(
                  color: context.subtleBg,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: border),
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Upload Bukti Transfer',
                      onPressed: _busy ? null : _pickProofPhoto,
                      icon: Icon(Icons.add_photo_alternate_outlined, color: accent, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    ),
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
                          controller: _ctrl,
                          minLines: 1,
                          maxLines: 5,
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.newline,
                          style: TextStyle(fontSize: 13.5, color: context.textMain),
                          decoration: InputDecoration.collapsed(
                            hintText: 'Tulis pesan...',
                            hintStyle: TextStyle(fontSize: 13, color: context.textSub),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Material(
                      color: _busy ? border : AppColors.primary,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: _busy ? null : () => _send(_ctrl.text),
                        child: const SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 19),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModernEmptyState(BuildContext context, Color accent, Color border) {
    Widget card(IconData icon, String title, String hint, Color color, VoidCallback onTap) => Expanded(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: border)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, size: 17, color: color),
                  const SizedBox(height: 6),
                  Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: context.textMain)),
                  Text(hint, style: TextStyle(fontSize: 10, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ),
        );

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Mau dibantu apa hari ini?', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.textMain)),
            const SizedBox(height: 4),
            Text('Harga otomatis dari katalog • dukung Pcs, Pack & Dus', style: TextStyle(fontSize: 11, color: context.textSub), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            Row(children: [
              card(Icons.point_of_sale_rounded, 'Jual Cepat', 'jual 1 dus @produk', accent, () {
                _ctrl.text = 'jual 1 @';
                _ctrl.selection = TextSelection.collapsed(offset: _ctrl.text.length);
                setState(() { _mentionMode = '@'; _mentionQuery = ''; });
              }),
              const SizedBox(width: 8),
              card(Icons.bar_chart_rounded, 'Cek Omset', 'omset hari ini', const Color(0xFF38BDF8), () => _send('omset hari ini')),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              card(Icons.inventory_2_outlined, 'Stok Kritis', 'stok bakal habis', const Color(0xFFF59E0B), () => _send('stok kritis')),
              const SizedBox(width: 8),
              card(Icons.receipt_outlined, 'Catat Biaya', 'biaya listrik 150rb', const Color(0xFFF87171), () {
                _ctrl.text = 'catat biaya ';
                _ctrl.selection = TextSelection.collapsed(offset: _ctrl.text.length);
              }),
            ]),
          ],
        ),
      ),
    );
  }

  Future<void> _exportChat() async {
    final text = _messages.map((m) => '${m.isUser ? 'Saya' : 'Asisten'}: ${m.text}').join('\n\n');
    final uri = Uri.parse('https://api.whatsapp.com/send?text=${Uri.encodeComponent(text)}');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      await Clipboard.setData(ClipboardData(text: text));
      if (mounted) AppToast.showSuccess(context, 'Riwayat chat disalin ke clipboard');
    }
  }

  void _showGuideDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ctx.surfaceColor,
        title: Text('Panduan Asisten Tokona', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ctx.textMain)),
        content: Text(
          '• Jual cepat: jual 1 dus @produk #pelanggan tunai (harga otomatis dari katalog)\n'
          '• Catat biaya: catat biaya listrik 150rb\n'
          '• Cek data: laporan hari ini / minggu ini / bulan ini\n'
          '• Tanya toko: stok mie / harga kopi / saldo rekening / kasbon\n'
          '• Tagih WA: tagih #pelanggan\n'
          '• Bukti TF: ketuk ikon galeri di kiri kolom ketik\n'
          '• Pengaturan: simpan api key <kunci>, ganti nama toko jadi <nama>, set target margin 20%, set pajak 0.5%',
          style: TextStyle(fontSize: 12, color: ctx.textSub, height: 1.5),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Mengerti')),
        ],
      ),
    );
  }

  Widget _toolChip(String label, Color color, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: color.withValues(alpha: context.isDark ? 0.16 : 0.09), borderRadius: BorderRadius.circular(99)), child: Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: color))),
      );
}
