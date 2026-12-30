import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/widgets/app_dialog.dart';
import 'package:tokona/core/widgets/app_toast.dart';
import 'package:tokona/core/widgets/modern_sheet_widgets.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/purchase/presentation/controllers/device_controller.dart';
import 'package:tokona/features/purchase/presentation/widgets/add_device_dialog.dart';

class DeviceManagementSheet extends ConsumerStatefulWidget {
  const DeviceManagementSheet({super.key});

  static Future<void> show(BuildContext context) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => const DeviceManagementSheet(),
      );

  @override
  ConsumerState<DeviceManagementSheet> createState() => _DeviceManagementSheetState();
}

class _DeviceManagementSheetState extends ConsumerState<DeviceManagementSheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final store = ref.read(authProvider).currentStore;
      if (store != null) ref.read(deviceListProvider.notifier).loadDevices(store.id);
    });
  }

  Future<void> _handleEdit(String dev) async {
    final updated = await AddDeviceDialog.show(context, initialName: dev);
    if (updated != null && updated != dev) {
      final store = ref.read(authProvider).currentStore;
      if (store != null) {
        await ref.read(deviceListProvider.notifier).updateDevice(store.id, dev, updated);
        if (mounted) {
          HapticFeedback.lightImpact();
          AppToast.showSuccess(context, 'Nama HP berhasil diubah');
        }
      }
    }
  }

  Future<void> _handleDelete(String dev) async {
    final confirmed = await AppDialog.showConfirmation(
      context,
      title: 'Hapus Device',
      message: 'Hapus tag "$dev"? Riwayat belanja lama tetap aman.',
      confirmText: 'Hapus',
      isDestructive: true,
    );
    if (confirmed == true) {
      final store = ref.read(authProvider).currentStore;
      if (store != null) {
        await ref.read(deviceListProvider.notifier).deleteDevice(store.id, dev);
        if (mounted) {
          HapticFeedback.lightImpact();
          AppToast.showSuccess(context, 'Perangkat $dev dihapus');
        }
      }
    }
  }

  Future<void> _handleAdd() async {
    final name = await AddDeviceDialog.show(context);
    if (name != null) {
      final store = ref.read(authProvider).currentStore;
      if (store != null) {
        await ref.read(deviceListProvider.notifier).addDevice(store.id, name);
        if (mounted) {
          HapticFeedback.lightImpact();
          AppToast.showSuccess(context, 'Perangkat $name ditambahkan');
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final accent = isDark ? const Color(0xFF2DD4BF) : AppColors.primary;
    final devices = ref.watch(deviceListProvider);

    return SafeArea(
      top: false,
      child: Container(
        height: MediaQuery.of(context).size.height * 0.72,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: const BorderRadius.vertical(top: Radius.circular(26))),
        child: Column(
          children: [
            ModernSheetHeader(
              title: 'Tag Device',
              subtitle: '${devices.length} perangkat belanja',
              icon: Icons.devices_other_rounded,
              onClose: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: devices.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.phone_android_rounded, size: 38, color: context.textSub.withValues(alpha: 0.7)),
                          const SizedBox(height: 8),
                          Text('Belum ada perangkat', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: context.textMain)),
                          const SizedBox(height: 2),
                          Text('Tambahkan label HP untuk belanja online', style: TextStyle(fontSize: 11, color: context.textSub)),
                        ],
                      ),
                    )
                  : ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      itemCount: devices.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final dev = devices[idx];
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                          decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: border, width: 0.9)),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.11), borderRadius: BorderRadius.circular(10)),
                                child: Icon(Icons.phone_android_rounded, size: 18, color: accent),
                              ),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(dev, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: context.textMain)),
                                    Text('Label akun belanja online', style: TextStyle(fontSize: 11, color: context.textSub)),
                                  ],
                                ),
                              ),
                              IconButton(icon: Icon(Icons.edit_outlined, size: 18, color: context.textSub), onPressed: () => _handleEdit(dev)),
                              IconButton(icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error), onPressed: () => _handleDelete(dev)),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _handleAdd,
                icon: const Icon(Icons.add_rounded, size: 19, color: Colors.white),
                label: const Text('Tambah Device', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5, color: Colors.white)),
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
