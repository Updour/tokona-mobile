import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/core/widgets/proof_photo_picker.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/customer/domain/models/customer_model.dart';
import 'package:tokona/features/customer/presentation/controllers/customer_controller.dart';
import 'package:tokona/features/payment/domain/models/payment_account_model.dart';
import 'package:tokona/features/payment/presentation/controllers/payment_account_controller.dart';
import 'package:tokona/features/pos/data/services/sale_adjustment_service.dart';
import 'package:tokona/features/pos/presentation/controllers/cart_controller.dart';
import 'package:tokona/features/pos/presentation/controllers/sale_controller.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_cart_customer_bar.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_cart_header.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_cart_item_tile.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_checkout_button.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_checkout_tab_bar.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_kasbon_due_date_card.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_payment_section.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_receipt_dialog.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_split_payment_card.dart';
import 'package:tokona/features/pos/presentation/widgets/pos_upsell_bar.dart';
import 'package:tokona/features/settings/presentation/controllers/app_appearance_controller.dart';
import 'package:tokona/features/settings/presentation/controllers/app_preferences_controller.dart';

class PosCartBottomSheet extends ConsumerStatefulWidget {
  const PosCartBottomSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const PosCartBottomSheet(),
    );
  }

  @override
  ConsumerState<PosCartBottomSheet> createState() => _PosCartBottomSheetState();
}

class _PosCartBottomSheetState extends ConsumerState<PosCartBottomSheet> {
  final _customerController = TextEditingController();
  final _discountController = TextEditingController();
  final _cashController = TextEditingController();
  final _splitAmt1Ctrl = TextEditingController();
  PaymentAccountModel? _selectedAccount;
  PaymentAccountModel? _splitAcc1;
  PaymentAccountModel? _splitAcc2;
  CustomerModel? _selectedCustomer;
  bool _isKasbonSelected = false;
  bool _isSplitPayment = false;
  int _activeTab = 0;
  String? _paymentProofPath;
  DateTime _selectedDueDate = DateTime.now().add(const Duration(days: 7));

  @override
  void initState() {
    super.initState();
    final store = ref.read(authProvider).currentStore;
    if (store != null) ref.read(paymentAccountListProvider.notifier).loadAccounts(store.id);
    final cart = ref.read(cartProvider);
    _customerController.text = cart.customerName ?? '';
    if (cart.customerPhone != null && cart.customerPhone!.isNotEmpty) {
      final customers = ref.read(customerListProvider).customers;
      final matched = customers.where((c) => c.phone == cart.customerPhone || (cart.customerName != null && c.name == cart.customerName));
      if (matched.isNotEmpty) {
        _selectedCustomer = matched.first;
      } else {
        _selectedCustomer = CustomerModel(
          id: '',
          storeId: store?.id ?? '',
          name: cart.customerName ?? '',
          phone: cart.customerPhone,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
      }
    }
    if (cart.discountAmount > 0) _discountController.text = CurrencyFormatter.formatNumber(cart.discountAmount);
    _cashController.text = CurrencyFormatter.formatNumber(cart.finalAmount);

    _discountController.addListener(() {
      final val = CurrencyFormatter.parse(_discountController.text);
      ref.read(cartProvider.notifier).setDiscount(val);
    });
    _cashController.addListener(() => setState(() {}));
    _splitAmt1Ctrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _customerController.dispose();
    _discountController.dispose();
    _cashController.dispose();
    _splitAmt1Ctrl.dispose();
    super.dispose();
  }

  Future<void> _handleCheckout({bool pendingTransfer = false}) async {
    final auth = ref.read(authProvider);
    final store = auth.currentStore;
    final user = auth.currentUser;
    final cart = ref.read(cartProvider);

    if (store == null || user == null) return;
    if (cart.hasStockIssue) return AppToast.showError(context, 'Stok barang tidak cukup');

    if (_isKasbonSelected && _selectedCustomer == null) {
      return AppToast.showWarning(context, 'Pilih pelanggan terlebih dahulu untuk transaksi Kasbon');
    }

    final accounts = ref.read(paymentAccountListProvider);
    final activeAccount = _selectedAccount ?? (accounts.isNotEmpty ? accounts.firstWhere((a) => a.type == 'cash', orElse: () => accounts.first) : null);
    final isCash = !_isKasbonSelected && !_isSplitPayment && (activeAccount == null || activeAccount.type == 'cash');
    final cashPaid = isCash ? CurrencyFormatter.parse(_cashController.text) : cart.finalAmount;

    String paymentMethod = _isKasbonSelected ? 'KASBON' : (activeAccount?.name ?? 'Kas Tunai');
    if (_isSplitPayment && !_isKasbonSelected && accounts.length >= 2) {
      final a1 = _splitAcc1 ?? accounts.first;
      final a2 = _splitAcc2 ?? accounts[1];
      if (a1.id == a2.id) return AppToast.showWarning(context, 'Pilih 2 rekening berbeda untuk bayar campuran');
      final v1 = CurrencyFormatter.parse(_splitAmt1Ctrl.text);
      final v2 = (cart.finalAmount - v1).clamp(0.0, double.infinity);
      if (v1 <= 0 || v2 <= 0) return AppToast.showWarning(context, 'Nominal split harus lebih dari Rp0 di kedua metode');
      paymentMethod = 'Split: ${a1.name} (${CurrencyFormatter.format(v1)}) + ${a2.name} (${CurrencyFormatter.format(v2)})';
    } else if (isCash && cashPaid < cart.finalAmount) {
      return AppToast.showWarning(context, 'Uang pembayaran kurang');
    }

    final customerName = _customerController.text.trim().isNotEmpty ? _customerController.text.trim() : _selectedCustomer?.name;
    final customerPhone = _selectedCustomer?.phone;
    ref.read(cartProvider.notifier).setCustomerName(customerName, customerPhone);

    final sale = await ref.read(saleControllerProvider.notifier).checkout(
      storeId: store.id, userId: user.id, customerId: _selectedCustomer?.id, customerName: customerName,
      customerPhone: customerPhone, cart: ref.read(cartProvider), cashPaid: (_isKasbonSelected || pendingTransfer) ? 0 : cashPaid,
      paymentMethod: paymentMethod,
      imagePath: _paymentProofPath, dueDate: _isKasbonSelected ? _selectedDueDate : null,
      pendingTransfer: pendingTransfer,
    );

    if (mounted && sale != null) {
      Navigator.of(context).pop();
      PosReceiptDialog.show(
        context, sale: sale, storeName: store.name, cashierName: user.fullName,
        customerPhone: sale.customerPhone ?? customerPhone, storeAddress: store.address, storePhone: store.phone,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final saleState = ref.watch(saleControllerProvider);
    final accounts = ref.watch(paymentAccountListProvider);

    ref.listen(saleControllerProvider, (prev, next) {
      if (next.errorMessage != null && next.errorMessage != prev?.errorMessage) AppToast.showError(context, next.errorMessage!);
    });
    ref.listen<double>(cartProvider.select((c) => c.finalAmount), (prev, next) {
      if (prev != null && next != prev && CurrencyFormatter.parse(_cashController.text) == prev) _cashController.text = CurrencyFormatter.formatNumber(next);
    });

    final preset = ref.watch(appAppearanceProvider).colorPreset;
    final useTabs = ref.watch(appPreferencesProvider).posCheckoutLayout == 'tabs';
    final isDark = context.isDark;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Transform.translate(offset: Offset(0, 26 * (1 - t)), child: Opacity(opacity: t, child: child)),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [isDark ? const Color(0xFF0F172A) : Color.alphaBlend(preset.primary.withValues(alpha: 0.06), context.scaffoldBg), context.scaffoldBg],
            stops: const [0.0, 0.28],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.22), blurRadius: 28, offset: const Offset(0, -6))],
        ),
        padding: EdgeInsets.fromLTRB(10, 12, 10, MediaQuery.of(context).viewInsets.bottom + 18),
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.92),
      child: Column(
        children: [
          Center(child: Container(width: 40, height: 4.5, decoration: BoxDecoration(color: context.textSub.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(99)))),
          const SizedBox(height: 12),
          PosCartHeader(totalItemCount: cart.totalItemCount, isNotEmpty: cart.isNotEmpty, preset: preset, customerController: _customerController),
          if (useTabs) ...[
            const SizedBox(height: 10),
            PosCheckoutTabBar(activeTab: _activeTab, itemCount: cart.totalItemCount, onTabChanged: (i) => setState(() => _activeTab = i)),
          ],
          const SizedBox(height: 12),
          Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!useTabs || _activeTab == 0) ...[
                      PosCartCustomerBar(controller: _customerController, selectedCustomer: _selectedCustomer, onCustomerChanged: (c) => setState(() => _selectedCustomer = c)),
                      const SizedBox(height: 10),
                      ...cart.items.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final item = entry.value;
                        return PosCartItemTile(
                          index: idx,
                          item: item,
                          onUpdateQty: (qty) {
                            final ok = ref.read(cartProvider.notifier).updateQuantity(idx, qty);
                            if (!ok) {
                              final factor = item.conversionFactor > 0 ? item.conversionFactor : 1.0;
                              final max = item.product.stockBase / factor;
                              final sisa = max == max.roundToDouble() ? max.toInt().toString() : max.toStringAsFixed(1);
                              AppToast.showWarning(context, 'Stok ${item.product.name} sudah maksimal (sisa $sisa ${item.unitName})');
                            }
                          },
                          onChangeUnit: (unit) => ref.read(cartProvider.notifier).changeUnit(idx, unit),
                          onUpdatePrice: (price) => ref.read(cartProvider.notifier).updateUnitPrice(idx, price),
                          onRemove: () => ref.read(cartProvider.notifier).removeItem(idx),
                        );
                      }),
                      if (!useTabs) const SizedBox(height: 6),
                      const PosUpsellBar(),
                    ],
                    if (!useTabs || _activeTab == 1) ...[
                      if (!_isKasbonSelected && accounts.length >= 2)
                        Align(
                          alignment: Alignment.centerRight,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: ActionChip(
                              avatar: Icon(_isSplitPayment ? Icons.call_split_rounded : Icons.payments_outlined, size: 14, color: _isSplitPayment ? Colors.white : AppColors.primary),
                              label: Text(_isSplitPayment ? 'Mode Split Aktif' : 'Bayar Campuran (Split)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _isSplitPayment ? Colors.white : context.textMain)),
                              backgroundColor: _isSplitPayment ? AppColors.primary : context.subtleBg,
                              side: BorderSide(color: _isSplitPayment ? AppColors.primary : (isDark ? Colors.white12 : AppColors.border)),
                              onPressed: () => setState(() { _isSplitPayment = !_isSplitPayment; if (_isSplitPayment && _splitAmt1Ctrl.text.isEmpty) _splitAmt1Ctrl.text = CurrencyFormatter.formatNumber((cart.finalAmount / 2).round()); }),
                            ),
                          ),
                        ),
                      FutureBuilder<double>(
                        future: ref.read(appPreferencesProvider).hppMethod == 'fifo' ? SaleAdjustmentService.previewFifoCartCost(cart.items) : Future.value(cart.items.fold<double>(0.0, (s, i) => s + (i.baseCostPrice * i.conversionFactor * i.quantity))),
                        builder: (context, snap) => PosPaymentSection(
                          subtotal: cart.subtotal, discount: cart.discountAmount, roundingAmount: cart.roundingAmount, finalAmount: cart.finalAmount,
                          totalCost: snap.data ?? cart.items.fold<double>(0.0, (s, i) => s + (i.baseCostPrice * i.conversionFactor * i.quantity)),
                          cashController: _cashController, discountController: _discountController, accounts: accounts,
                          selectedAccount: _selectedAccount ?? (accounts.isNotEmpty ? accounts.firstWhere((a) => a.type == 'cash', orElse: () => accounts.first) : null),
                          isKasbonSelected: _isKasbonSelected,
                          onAccountSelected: (acc) => setState(() { _isKasbonSelected = false; _isSplitPayment = false; _selectedAccount = acc; if (acc.type != 'cash') _cashController.text = CurrencyFormatter.formatNumber(cart.finalAmount); }),
                          onKasbonSelected: () => setState(() { _isKasbonSelected = true; _isSplitPayment = false; }),
                          onQuickCashSelected: (amount) => _cashController.text = CurrencyFormatter.formatNumber(amount),
                          onSavePendingTransfer: () => _handleCheckout(pendingTransfer: true),
                          splitPaymentOverride: (_isSplitPayment && accounts.length >= 2) ? PosSplitPaymentCard(finalAmount: cart.finalAmount, accounts: accounts, account1: _splitAcc1 ?? accounts.first, account2: _splitAcc2 ?? accounts[1], amount1Ctrl: _splitAmt1Ctrl, onAccount1Changed: (a) => setState(() => _splitAcc1 = a), onAccount2Changed: (a) => setState(() => _splitAcc2 = a)) : null,
                        ),
                      ),
                      if (_isKasbonSelected) PosKasbonDueDateCard(selectedDueDate: _selectedDueDate, onDueDateChanged: (d) => setState(() => _selectedDueDate = d)),
                      const SizedBox(height: 10),
                      ProofPhotoPicker(imagePath: _paymentProofPath, label: _isKasbonSelected ? 'Bukti Kasbon' : (_selectedAccount != null && _selectedAccount!.type != 'cash' ? 'Bukti ${_selectedAccount!.name}' : 'Bukti Bayar'), hint: 'Kamera / Galeri (opsional)', onImagePicked: (p) => setState(() => _paymentProofPath = p)),
                    ],
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
              decoration: BoxDecoration(color: context.scaffoldBg, border: Border(top: BorderSide(color: isDark ? Colors.white12 : const Color(0xFFE2E8F0)))),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text('Total Tagihan', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: context.textSub)),
                    Text(CurrencyFormatter.format(cart.finalAmount), style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: preset.primary), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]),
                ),
                const SizedBox(width: 12),
                PosCheckoutButton(isProcessing: saleState.isProcessing, isEmpty: cart.isEmpty, isKasbon: _isKasbonSelected, onCheckout: _handleCheckout),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}
