import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';
import 'package:tokona/core/theme/app_typography.dart';
import 'package:tokona/features/auth/domain/models/store_model.dart';

class ProfileStoreCard extends StatelessWidget {
  final StoreModel? store;

  const ProfileStoreCard({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final border = isDark ? Colors.white10 : const Color(0xFFE2E8F0);
    final green = isDark ? const Color(0xFF4ADE80) : const Color(0xFF059669);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border, width: 0.9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: isDark ? 0.22 : 0.11),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(Icons.storefront_rounded, color: isDark ? const Color(0xFF2DD4BF) : AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store?.name ?? 'Tokona Store',
                      style: AppTypography.headingSmall.copyWith(fontSize: 15.5, fontWeight: FontWeight.w800, color: context.textMain),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(width: 6, height: 6, decoration: BoxDecoration(color: green, shape: BoxShape.circle)),
                        const SizedBox(width: 5),
                        Text('Toko Aktif • Offline siap', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: context.textSub)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(color: context.subtleBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: border, width: 0.8)),
            child: Column(
              children: [
                _buildInfoRow(context, icon: Icons.location_on_outlined, iconColor: const Color(0xFFE11D48), text: store?.address?.isNotEmpty == true ? store!.address! : 'Alamat belum diatur'),
                Divider(height: 12, color: border),
                _buildInfoRow(context, icon: Icons.phone_outlined, iconColor: const Color(0xFF2563EB), text: store?.phone?.isNotEmpty == true ? store!.phone! : 'Nomor kontak belum diatur'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(BuildContext context, {required IconData icon, required Color iconColor, required String text}) => Row(
        children: [
          Icon(icon, size: 15, color: context.isDark ? Color.lerp(iconColor, Colors.white, 0.22)! : iconColor),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: context.textMain), maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
      );
}
