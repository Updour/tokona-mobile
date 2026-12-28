import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/core/widgets/modern_sheet_widgets.dart';
import 'package:tokona/features/auth/presentation/widgets/auth_text_field.dart';
import 'package:tokona/features/product/presentation/controllers/unit_preset_controller.dart';

class UnitPresetSheet extends ConsumerStatefulWidget {
  const UnitPresetSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const UnitPresetSheet(),
    );
  }

  @override
  ConsumerState<UnitPresetSheet> createState() => _UnitPresetSheetState();
}

class _UnitPresetSheetState extends ConsumerState<UnitPresetSheet> {
  final _unitController = TextEditingController();

  @override
  void dispose() {
    _unitController.dispose();
    super.dispose();
  }

  Future<void> _handleAdd() async {
    final added = await ref.read(unitPresetProvider.notifier).addUnit(_unitController.text);
    if (!mounted) return;
    if (added) {
      HapticFeedback.lightImpact();
      _unitController.clear();
      AppToast.showSuccess(context, 'Satuan ditambahkan');
    } else {
      AppToast.showWarning(context, 'Satuan kosong atau sudah ada');
    }
  }

  @override
  Widget build(BuildContext context) {
    final units = ref.watch(unitPresetProvider);

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.22), blurRadius: 28, offset: const Offset(0, -6)),
        ],
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ModernSheetHeader(
              title: 'Master Satuan',
              subtitle: 'Quick pick satuan dasar & kemasan',
              icon: Icons.straighten_rounded,
              accentColor: context.primaryColor,
              onClose: () => Navigator.of(context).pop(),
              trailingAction: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  ref.read(unitPresetProvider.notifier).resetDefaults();
                  AppToast.showInfo(context, 'Satuan dikembalikan ke default');
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12)),
                  child: Text('Reset', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: context.textSub)),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: AuthTextField(
                    controller: _unitController,
                    label: 'Tambah Satuan Baru',
                    hint: 'Contoh: Krat, Renceng, Box',
                    prefixIcon: Icons.add_circle_outline_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _handleAdd,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                    ),
                    child: const Text('Tambah', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'SATUAN AKTIF (${units.length})',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: context.textSub, letterSpacing: 0.6),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: units.map((unit) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: context.subtleBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(unit, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: context.textMain)),
                      if (units.length > 1) ...[
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () {
                            HapticFeedback.selectionClick();
                            ref.read(unitPresetProvider.notifier).removeUnit(unit);
                          },
                          child: Icon(Icons.close_rounded, size: 15, color: context.textSub),
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
