import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/auth/presentation/widgets/add_staff_dialog.dart';
import 'package:tokona/features/auth/presentation/widgets/staff_management_sheet.dart';
import 'package:tokona/features/settings/presentation/widgets/rbac_management_sheet.dart';

class ProfileStaffManagementCard extends ConsumerWidget {
  const ProfileStaffManagementCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).currentUser;
    final store = ref.watch(authProvider).currentStore;

    if (user == null || !user.isOwner || store == null) {
      return const SizedBox.shrink();
    }

    final isDark = context.isDark;
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primaryDark;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF131C2E) : context.surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFE2E8F0), width: 0.9),
        boxShadow: [
          BoxShadow(color: AppColors.primary.withValues(alpha: isDark ? 0.12 : 0.07), blurRadius: 18, offset: const Offset(0, 6)),
          BoxShadow(color: Colors.black.withValues(alpha: isDark ? 0.26 : 0.04), blurRadius: 12, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: accent.withValues(alpha: isDark ? 0.18 : 0.12), borderRadius: BorderRadius.circular(11)),
                child: Icon(Icons.people_alt_rounded, color: accent, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pengguna & Pairing Kasir', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: context.textMain)),
                    const SizedBox(height: 1),
                    Text('Kelola staf & pairing HP kasir', style: TextStyle(fontSize: 11, color: context.textSub), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.16 : 0.10),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: accent.withValues(alpha: 0.28)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.devices_rounded, size: 10.5, color: accent),
                    const SizedBox(width: 3.5),
                    Text('Multi-Device', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: accent)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    gradient: AppColors.primaryGradient,
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      AddStaffDialog.show(context, storeId: store.id, onStaffAdded: () {});
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                    ),
                    child: const Text('Tambah Staf', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: Colors.white)),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      StaffManagementSheet.show(context);
                    },
                    icon: const Icon(Icons.qr_code_scanner_rounded, size: 15, color: AppColors.primaryDark),
                    label: const Text('Pairing', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: AppColors.primaryDark)),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppColors.primary.withValues(alpha: 0.4), width: 1.2),
                      backgroundColor: AppColors.primaryContainer.withValues(alpha: 0.45),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              RbacManagementSheet.show(context);
            },
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: context.subtleBg,
              ),
              child: Row(
                children: [
                  Icon(Icons.shield_outlined, size: 15, color: context.primaryColor),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Atur Hak Akses Menu Kasir & Admin',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: context.textMain),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 16, color: context.primaryColor),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
