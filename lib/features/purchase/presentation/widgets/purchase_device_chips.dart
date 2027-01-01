import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/features/auth/presentation/controllers/auth_controller.dart';
import 'package:tokona/features/purchase/presentation/controllers/device_controller.dart';
import 'package:tokona/features/purchase/presentation/widgets/device_management_sheet.dart';

class PurchaseDeviceChips extends ConsumerWidget {
  final String? selectedDevice;
  final ValueChanged<String> onDeviceSelected;

  const PurchaseDeviceChips({
    super.key,
    required this.selectedDevice,
    required this.onDeviceSelected,
  });

  static const List<String> fallbackDevices = ['HP 1', 'HP 2', 'HP 3'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(authProvider).currentStore;
    final deviceList = ref.watch(deviceListProvider);
    final devices = deviceList.isEmpty ? fallbackDevices : deviceList;

    if (deviceList.isEmpty && store != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(deviceListProvider.notifier).loadDevices(store.id);
      });
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Row(
                children: [
                  const Icon(Icons.smartphone_outlined, size: 15, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Akun HP Belanja',
                      style: AppTypography.labelMedium.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => DeviceManagementSheet.show(context),
              borderRadius: BorderRadius.circular(6),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.tune_rounded, size: 13, color: AppColors.primary),
                    SizedBox(width: 4),
                    Text(
                      'Kelola',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ...devices.map((dev) {
                final isSelected = selectedDevice == dev;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: Icon(
                      Icons.phone_android_rounded,
                      size: 14,
                      color: isSelected ? Colors.white : context.textSub,
                    ),
                    label: Text(
                      dev,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected ? Colors.white : context.textMain,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: AppColors.primary,
                    backgroundColor: context.subtleBg,
                    showCheckmark: false,
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: isSelected ? AppColors.primary : (context.isDark ? Colors.white12 : AppColors.border)),
                    ),
                    onSelected: (selected) {
                      if (selected) onDeviceSelected(dev);
                    },
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}
