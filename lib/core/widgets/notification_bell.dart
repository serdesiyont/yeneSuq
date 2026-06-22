import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../animations/pulse.dart';
import '../../features/products/application/product_providers.dart';

/// App-bar bell that surfaces the low-stock count as a small red badge.
/// Pulses while there is something needing attention.
class NotificationBell extends ConsumerWidget {
  final VoidCallback? onTap;

  const NotificationBell({super.key, this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(lowStockCountProvider);

    final bell = IconButton(
      icon: const Icon(Icons.notifications_outlined),
      color: AppColors.textBody,
      onPressed: onTap,
    );

    if (count == 0) return bell;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        bell,
        Positioned(
          right: 6,
          top: 6,
          child: Pulse(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              constraints: const BoxConstraints(minWidth: 18),
              decoration: BoxDecoration(
                color: AppColors.danger,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.surface, width: 1.5),
              ),
              child: Text(
                count > 9 ? '9+' : '$count',
                textAlign: TextAlign.center,
                style: AppType.micro.copyWith(
                  color: Colors.white,
                  fontSize: 10,
                  letterSpacing: 0,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
