import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/money.dart';
import '../i18n/strings.dart';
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

  factory StatusChip.paid() => StatusChip(
        text: tr('PAID'),
        bg: AppColors.successBg,
        fg: AppColors.success,
      );

  factory StatusChip.partial() => StatusChip(
        text: tr('PARTIAL'),
        bg: AppColors.warningBg,
        fg: AppColors.warning,
      );

  factory StatusChip.credit() => StatusChip(
        text: tr('CREDIT'),
        bg: AppColors.dangerBg,
        fg: AppColors.danger,
      );

  factory StatusChip.inStock(num qty) => StatusChip(
        text: '${Money.qty(qty)} ${tr('in stock')}',
        bg: AppColors.successBg,
        fg: AppColors.success,
      );

  factory StatusChip.lowStock(num qty) => StatusChip(
        text: '${tr('Low')} · ${Money.qty(qty)} ${tr('left')}',
        bg: AppColors.warningBg,
        fg: AppColors.warning,
        pulse: true,
      );

  factory StatusChip.outOfStock() => StatusChip(
        text: tr('Out'),
        bg: AppColors.dangerBg,
        fg: AppColors.danger,
      );

  factory StatusChip.open() => StatusChip(
        text: tr('OPEN'),
        bg: AppColors.warningBg,
        fg: AppColors.warning,
      );

  factory StatusChip.settled() => StatusChip(
        text: tr('SETTLED'),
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
