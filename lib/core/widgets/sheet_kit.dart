import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Shared building blocks for the ShopTrack-style add bottom sheets:
/// a rounded scrollable sheet with a grip + title + close, uppercase labels,
/// soft-filled inputs, and a green gradient save button.

class SheetScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  /// Attach a [DraggableScrollableSheet]'s controller so the sheet can be
  /// dragged/expanded by its content.
  final ScrollController? scrollController;
  const SheetScaffold({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.scrollController,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        controller: scrollController,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: AppType.h2.copyWith(fontWeight: FontWeight.w800)),
                        if (subtitle != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(subtitle!, style: AppType.caption),
                          ),
                      ],
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(color: AppColors.surface2, shape: BoxShape.circle),
                      child: Icon(Icons.close, size: 18, color: AppColors.textMuted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class SheetLabel extends StatelessWidget {
  final String text;
  const SheetLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text.toUpperCase(),
          style: AppType.micro.copyWith(color: AppColors.textBody, letterSpacing: 0.6),
        ),
      );
}

class SheetField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool number;
  final bool dense;
  final String? prefix;
  final String? suffix;
  final Color? activeBorder;
  final ValueChanged<String>? onChanged;
  const SheetField({
    super.key,
    required this.controller,
    required this.hint,
    this.number = false,
    this.dense = false,
    this.prefix,
    this.suffix,
    this.activeBorder,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
      style: AppType.bodyStrong,
      decoration: InputDecoration(
        hintText: hint,
        prefixText: prefix,
        suffixText: suffix,
        isDense: true,
        filled: true,
        fillColor: AppColors.surface2,
        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: dense ? 8 : 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: activeBorder ?? AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}

class SheetSaveButton extends StatelessWidget {
  final String label;
  final bool enabled;
  final bool loading;
  final VoidCallback onTap;
  const SheetSaveButton({
    super.key,
    required this.label,
    this.enabled = true,
    this.loading = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final on = enabled && !loading;
    return Opacity(
      opacity: on ? 1 : 0.4,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: on ? onTap : null,
          borderRadius: BorderRadius.circular(AppRadii.control),
          child: Container(
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [AppColors.c15803D, AppColors.c16A34A]),
              borderRadius: BorderRadius.circular(AppRadii.control),
            ),
            child: loading
                ? const SizedBox(
                    width: 20, height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, valueColor: AlwaysStoppedAnimation(Colors.white)),
                  )
                : Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.white)),
          ),
        ),
      ),
    );
  }
}
