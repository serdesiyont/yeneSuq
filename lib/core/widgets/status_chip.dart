import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../animations/pulse.dart';

class StatusChip extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  final bool pulse;

  const StatusChip({
    super.key,
    required this.text,
    required this.bg,
    required this.fg,
    this.pulse = false,
  });

  factory StatusChip.paid() => const StatusChip(
        text: 'PAID',
        bg: AppColors.successBg,
        fg: AppColors.success,
      );

  factory StatusChip.partial() => const StatusChip(
        text: 'PARTIAL',
        bg: AppColors.warningBg,
        fg: AppColors.warning,
      );

  factory StatusChip.credit() => const StatusChip(
        text: 'CREDIT',
        bg: AppColors.dangerBg,
        fg: AppColors.danger,
      );

  factory StatusChip.inStock(num qty) => StatusChip(
        text: '${Money.qty(qty)} in stock',
        bg: AppColors.successBg,
        fg: AppColors.success,
      );

  factory StatusChip.lowStock(num qty) => StatusChip(
        text: 'Low · ${Money.qty(qty)} left',
        bg: AppColors.warningBg,
        fg: AppColors.warning,
        pulse: true,
      );

  factory StatusChip.outOfStock() => const StatusChip(
        text: 'Out',
        bg: AppColors.dangerBg,
        fg: AppColors.danger,
      );

  factory StatusChip.open() => const StatusChip(
        text: 'OPEN',
        bg: AppColors.warningBg,
        fg: AppColors.warning,
      );

  factory StatusChip.settled() => const StatusChip(
        text: 'SETTLED',
        bg: AppColors.successBg,
        fg: AppColors.success,
      );

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: fg,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: AppType.micro.copyWith(color: fg),
          ),
        ],
      ),
    );
    return pulse ? Pulse(child: chip) : chip;
  }
}
