import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'primary_button.dart';

Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required Widget title,
  required Widget content,
  String? actionLabel,
  VoidCallback? onAction,
  bool loading = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 32,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            title,
            const SizedBox(height: 16),
            content,
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              PrimaryButton(
                label: actionLabel,
                onPressed: onAction,
                loading: loading,
              ),
            ],
          ],
        ),
      );
    },
  );
}
