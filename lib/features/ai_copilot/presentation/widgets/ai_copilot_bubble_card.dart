import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/core/utils/currency_formatter.dart';
import 'package:tokona/features/ai_copilot/data/services/ai_copilot_general_actions.dart';
import 'package:tokona/features/ai_copilot/data/services/ai_copilot_parser.dart';
import 'package:tokona/features/ai_copilot/presentation/widgets/ai_copilot_proof_card.dart';
import 'package:url_launcher/url_launcher.dart';

class CopilotMsg {
  final bool isUser;
  final String text;
  final CopilotSaleDraft? sale;
  final CopilotExpenseDraft? expense;
  final CopilotGeneralAction? action;
  final String? imagePath;
  final List<PendingTransferInvoice> pendingInvoices;
  final String? providerUsed;
  final String? retryQuery;
  bool done;

  CopilotMsg({
    required this.isUser,
    required this.text,
    this.sale,
    this.expense,
    this.action,
    this.imagePath,
    this.pendingInvoices = const [],
    this.providerUsed,
    this.retryQuery,
  }) : done = false;
}

class AiCopilotBubbleCard extends StatelessWidget {
  final CopilotMsg message;
  final Color accent;
  final Color border;
  final VoidCallback onDismiss;
  final VoidCallback onConfirmSale;
  final VoidCallback onConfirmExpense;
  final VoidCallback? onConfirmAction;
  final ValueChanged<PendingTransferInvoice>? onMarkTransferPaid;
  final ValueChanged<String>? onRetry;
  final ValueChanged<String>? onEditMessage;
  final ValueChanged<String>? onResendMessage;

  const AiCopilotBubbleCard({
    super.key,
    required this.message,
    required this.accent,
    required this.border,
    required this.onDismiss,
    required this.onConfirmSale,
    required this.onConfirmExpense,
    this.onConfirmAction,
    this.onMarkTransferPaid,
    this.onRetry,
    this.onEditMessage,
    this.onResendMessage,
  });

  void _showMessageActions(BuildContext context) {
    if (message.text.trim().isEmpty) return;
    HapticFeedback.mediumImpact();
    Widget actionChip(IconData icon, String label, VoidCallback onTap) => InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: accent),
                const SizedBox(height: 3),
                Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.textMain)),
              ],
            ),
          ),
        );

    showDialog<void>(
      context: context,
      barrierColor: Colors.black38,
      builder: (dlgCtx) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 32),
        child: UnconstrainedBox(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                actionChip(Icons.copy_rounded, 'Salin', () async {
                  Navigator.of(dlgCtx).pop();
                  await Clipboard.setData(ClipboardData(text: message.text));
                  if (context.mounted) AppToast.showSuccess(context, 'Pesan disalin');
                }),
                if (message.isUser && onEditMessage != null)
                  actionChip(Icons.edit_outlined, 'Edit', () {
                    Navigator.of(dlgCtx).pop();
                    onEditMessage!(message.text);
                  }),
                if (message.isUser && onResendMessage != null)
                  actionChip(Icons.refresh_rounded, 'Kirim Ulang', () {
                    Navigator.of(dlgCtx).pop();
                    onResendMessage!(message.text);
                  }),
                if (!message.isUser && message.retryQuery != null && onRetry != null)
                  actionChip(Icons.refresh_rounded, 'Ulangi', () {
                    Navigator.of(dlgCtx).pop();
                    onRetry!(message.retryQuery!);
                  }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<InlineSpan> _buildLinkedSpans(String text, Color baseColor, Color linkColor) {
    final regex = RegExp(r'(https?://[^\s]+)');
    final spans = <InlineSpan>[];
    int last = 0;
    for (final m in regex.allMatches(text)) {
      if (m.start > last) {
        spans.add(TextSpan(text: text.substring(last, m.start), style: TextStyle(fontSize: 12.2, color: baseColor, height: 1.38)));
      }
      final url = m.group(0)!;
      spans.add(TextSpan(
        text: url,
        style: TextStyle(fontSize: 12.2, color: linkColor, decoration: TextDecoration.underline, fontWeight: FontWeight.w600, height: 1.38),
        recognizer: TapGestureRecognizer()
          ..onTap = () {
            final uri = Uri.tryParse(url);
            if (uri != null) launchUrl(uri, mode: LaunchMode.externalApplication);
          },
      ));
      last = m.end;
    }
    if (last < text.length) {
      spans.add(TextSpan(text: text.substring(last), style: TextStyle(fontSize: 12.2, color: baseColor, height: 1.38)));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final sale = message.sale;
    final exp = message.expense;
    final act = message.action;
    final textColor = message.isUser ? Colors.white : context.textMain;
    final linkColor = message.isUser ? const Color(0xFFCCFBF1) : accent;

    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () => _showMessageActions(context),
        child: Container(
        margin: EdgeInsets.only(
          bottom: 8,
          left: isUser ? 44 : 0,
          right: isUser ? 0 : 28,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          gradient: isUser
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF0D9488), Color(0xFF0F766E)],
                )
              : null,
          color: isUser ? null : (context.isDark ? const Color(0xFF172233) : const Color(0xFFF1F5F9)),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 5),
            bottomRight: Radius.circular(isUser ? 5 : 18),
          ),
          border: isUser ? null : Border.all(color: context.isDark ? Colors.white10 : const Color(0xFFE2E8F0)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText.rich(TextSpan(children: _buildLinkedSpans(message.text, textColor, linkColor))),
            if (sale != null && !message.done) ...[
              const SizedBox(height: 6),
              Text('${sale.qty.toStringAsFixed(0)} ${sale.unitName} × ${sale.product.name} @ ${CurrencyFormatter.format(sale.unitPrice)}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: accent)),
              Text('Total ${CurrencyFormatter.format(sale.total)} • ${sale.paymentMethod}${sale.customer != null ? ' • ${sale.customer!.name}' : ''}', style: TextStyle(fontSize: 10.5, color: context.textSub)),
              const SizedBox(height: 8),
              _confirmRow('Konfirmasi', onConfirmSale),
            ],
            if (exp != null && !message.done) ...[
              const SizedBox(height: 6),
              Text('${exp.title} • ${CurrencyFormatter.format(exp.amount)}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: accent)),
              const SizedBox(height: 8),
              _confirmRow('Simpan Biaya', onConfirmExpense),
            ],
            if (act != null && !message.done) ...[
              const SizedBox(height: 6),
              Text(act.title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: accent)),
              Text(act.preview, style: TextStyle(fontSize: 10.5, color: context.textSub)),
              const SizedBox(height: 8),
              _confirmRow('Terapkan', onConfirmAction ?? () {}),
            ],
            if (message.imagePath != null && !message.done)
              AiCopilotProofCard(
                imagePath: message.imagePath!,
                pendingInvoices: message.pendingInvoices,
                onMarkPaid: (inv) => onMarkTransferPaid?.call(inv),
                onDismiss: onDismiss,
              ),
            if (!isUser && (message.providerUsed != null || message.retryQuery != null)) ...[
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (message.providerUsed != null)
                    Tooltip(
                      message: message.providerUsed!,
                      child: Icon(_providerIcon(message.providerUsed!), size: 13, color: context.textSub),
                    ),
                  if (message.providerUsed != null && message.retryQuery != null) const SizedBox(width: 8),
                  if (message.retryQuery != null && onRetry != null)
                    InkWell(
                      onTap: () => onRetry!(message.retryQuery!),
                      borderRadius: BorderRadius.circular(6),
                      child: Tooltip(
                        message: 'Ulangi',
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(Icons.refresh_rounded, size: 14, color: accent),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
        ),
      ),
    );
  }

  IconData _providerIcon(String p) => switch (p.toLowerCase()) {
        'groq' => Icons.bolt_rounded,
        'deepseek' => Icons.psychology_rounded,
        'openrouter' => Icons.hub_rounded,
        'claude' || 'openai' => Icons.smart_toy_outlined,
        _ => Icons.auto_awesome_rounded,
      };

  Widget _confirmRow(String okLabel, VoidCallback onOk) => Row(children: [
        TextButton(onPressed: onDismiss, child: const Text('Batal', style: TextStyle(fontSize: 11.5))),
        const Spacer(),
        ElevatedButton(
          onPressed: onOk,
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), minimumSize: Size.zero),
          child: Text(okLabel, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
        ),
      ]);
}
