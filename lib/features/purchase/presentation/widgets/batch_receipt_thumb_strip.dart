import 'dart:io';
import 'package:flutter/material.dart';
import 'package:tokona/core/theme/app_colors.dart';

class BatchReceiptThumbItem {
  final String path;
  final bool saved;
  final bool skipped;

  const BatchReceiptThumbItem({
    required this.path,
    required this.saved,
    required this.skipped,
  });
}

class BatchReceiptThumbStrip extends StatelessWidget {
  final List<BatchReceiptThumbItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback? onAddMore;

  const BatchReceiptThumbStrip({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    this.onAddMore,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final idleBorder = isDark ? const Color(0xFF334155) : AppColors.border;
    final total = items.length + (onAddMore != null ? 1 : 0);

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: total,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (_, idx) {
          if (idx == items.length && onAddMore != null) {
            return InkWell(
              onTap: onAddMore,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: isDark ? 0.18 : 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.45)),
                ),
                child: Icon(
                  Icons.add_photo_alternate_outlined,
                  size: 18,
                  color: isDark ? const Color(0xFF2DD4BF) : AppColors.primary,
                ),
              ),
            );
          }
          final item = items[idx];
          final active = idx == currentIndex;
          final ring = item.saved
              ? const Color(0xFF10B981)
              : (active ? AppColors.primary : idleBorder);
          return InkWell(
            onTap: () => onSelect(idx),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: ring, width: active ? 2.2 : 1.2),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Image.file(
                      File(item.path),
                      cacheWidth: 96,
                      cacheHeight: 96,
                      gaplessPlayback: true,
                      fit: BoxFit.cover,
                    ),
                  ),
                  if (item.saved)
                    Container(
                      color: Colors.black38,
                      child: const Icon(Icons.check_rounded, color: Color(0xFF4ADE80), size: 18),
                    ),
                  if (item.skipped && !item.saved)
                    Container(
                      color: Colors.black45,
                      child: const Icon(Icons.skip_next_rounded, color: Colors.white70, size: 18),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
