import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../i18n/strings.dart';

enum PaymentType { paid, partial, credit }

class SegmentedPayment extends StatelessWidget {
  final PaymentType value;
  final ValueChanged<PaymentType> onChanged;

  const SegmentedPayment({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          _Segment(
            label: tr('Paid'),
            isSelected: value == PaymentType.paid,
            onTap: () => onChanged(PaymentType.paid),
          ),
          _Segment(
            label: tr('Partial'),
            isSelected: value == PaymentType.partial,
            onTap: () => onChanged(PaymentType.partial),
          ),
          _Segment(
            label: tr('Credit'),
            isSelected: value == PaymentType.credit,
            onTap: () => onChanged(PaymentType.credit),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _Segment({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(
            label,
            style: AppType.label.copyWith(
              color: isSelected ? Colors.white : AppColors.textBody,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
