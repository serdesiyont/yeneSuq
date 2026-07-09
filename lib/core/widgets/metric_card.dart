import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../animations/animated_count.dart';

class MetricCard extends StatelessWidget {
  final String label;
  final num value;
  final bool money;

  /// Optional override that renders [valueText] instead of the animated [value]
  /// (e.g. "3 items").
  final String? valueText;

  /// Tint for the hero number (defaults to [AppColors.textStrong]).
  final Color? valueColor;

  /// Small caption shown under the number (e.g. "79% of sales").
  final String? sublabel;
  final Color? sublabelColor;

  /// Leading icon for the sublabel (e.g. a trend arrow).
  final IconData? sublabelIcon;

  /// Shows a trailing "→" on the sublabel to hint the card is a link.
  final bool linkArrow;

  /// Legacy: tinted icon chip in the top-right corner (used by Reports).
  final IconData? icon;
  final Color? iconColor;

  final VoidCallback? onTap;

  const MetricCard({
    super.key,
    required this.label,
    this.value = 0,
    this.money = false,
    this.valueText,
    this.valueColor,
    this.sublabel,
    this.sublabelColor,
    this.sublabelIcon,
    this.linkArrow = false,
    this.icon,
    this.iconColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final numberStyle = AppType.h1.copyWith(
      color: valueColor ?? AppColors.textStrong,
      fontFeatures: AppType.tabular,
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadii.card),
            border: Border.all(color: AppColors.border),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(child: Text(label, style: AppType.caption)),
                  if (icon != null)
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: iconColor?.withValues(alpha: 0.1) ??
                            AppColors.primaryTint,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        icon,
                        size: 20,
                        color: iconColor ?? AppColors.primary,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (valueText != null)
                Text(valueText!, style: numberStyle)
              else
                AnimatedCount(value: value, money: money, style: numberStyle),
              if (sublabel != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    if (sublabelIcon != null) ...[
                      Icon(sublabelIcon,
                          size: 14,
                          color: sublabelColor ?? AppColors.textMuted),
                      const SizedBox(width: 4),
                    ],
                    Flexible(
                      child: Text(
                        sublabel!,
                        style: AppType.caption.copyWith(
                          color: sublabelColor ?? AppColors.textMuted,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (linkArrow) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_forward,
                          size: 14,
                          color: sublabelColor ?? AppColors.textMuted),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
