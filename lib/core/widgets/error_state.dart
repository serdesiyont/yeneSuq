import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../i18n/strings.dart';

/// Friendly, consistent error view for failed async loads.
///
/// Replaces ad-hoc `Text('Error: $e')` blocks. Keeps the message short and
/// offers a retry affordance so the user always has a recovery path.
class ErrorState extends StatelessWidget {
  final String? message;
  final VoidCallback? onRetry;

  const ErrorState({
    super.key,
    this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.dangerBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cloud_off_outlined,
                size: 38,
                color: AppColors.danger,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              tr('Something went wrong'),
              style: AppType.title,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message ?? tr('Please try again in a moment.'),
              style: AppType.caption,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 24),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: AppColors.border, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  textStyle: AppType.label,
                ),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh, size: 20),
                label: Text(tr('Try again')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
