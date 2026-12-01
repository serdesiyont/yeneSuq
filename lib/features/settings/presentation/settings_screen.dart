import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/utils/units.dart';
import '../../onboarding/application/onboarding_providers.dart';
import '../application/settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unitsAsync = ref.watch(unitsProvider);
    final categoriesAsync = ref.watch(categoriesProvider);
    final isDark = ref.watch(themeModeProvider) == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(title: Text(tr('Settings'), style: AppType.h1)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: isDark,
              onChanged: (v) => ref.read(themeModeProvider.notifier).setDark(v),
              activeThumbColor: AppColors.primary,
              secondary: Icon(
                isDark ? Icons.dark_mode : Icons.light_mode,
                color: AppColors.primary,
              ),
              title: Text(tr('Dark mode'), style: AppType.bodyStrong),
              subtitle: Text(isDark ? tr('On') : tr('Off'), style: AppType.caption),
            ),
          ),
          const SizedBox(height: 16),
          _SettingsCard(
            title: tr('Measurement Units'),
            subtitle: tr('Units you can use when adding, selling or crediting a product — e.g. kg, cm, cm2, litre.'),
            valuesAsync: unitsAsync,
            label: Units.label,
            removable: (u) => u != Units.base,
            onAdd: (v) => ref.read(unitsProvider.notifier).add(v),
            onRemove: (v) => ref.read(unitsProvider.notifier).remove(v),
            addTitle: tr('Add unit'),
            addHint: tr('e.g. cm, cm2, litre'),
            lowercase: true,
          ),
          const SizedBox(height: 16),
          _SettingsCard(
            title: tr('Product Categories'),
            subtitle: tr('Categories you can tag a product with when adding it — e.g. Beverages, Food, Supplies.'),
            valuesAsync: categoriesAsync,
            label: (c) => c,
            removable: (_) => true,
            onAdd: (v) => ref.read(categoriesProvider.notifier).add(v),
            onRemove: (v) => ref.read(categoriesProvider.notifier).remove(v),
            addTitle: tr('Add category'),
            addHint: tr('e.g. Bakery, Cleaning'),
            lowercase: false,
          ),
        ],
      ),
    );
  }

}

class _SettingsCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final AsyncValue<List<String>> valuesAsync;
  final String Function(String) label;
  final bool Function(String) removable;
  final Future<void> Function(String) onAdd;
  final Future<void> Function(String) onRemove;
  final String addTitle;
  final String addHint;
  final bool lowercase;

  const _SettingsCard({
    required this.title,
    required this.subtitle,
    required this.valuesAsync,
    required this.label,
    required this.removable,
    required this.onAdd,
    required this.onRemove,
    required this.addTitle,
    required this.addHint,
    required this.lowercase,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppType.h2),
          const SizedBox(height: 4),
          Text(subtitle, style: AppType.caption),
          const SizedBox(height: 16),
          valuesAsync.when(
            data: (values) => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: values.map((v) {
                final canRemove = removable(v);
                return Chip(
                  label: Text(label(v)),
                  backgroundColor: AppColors.surface2,
                  side: BorderSide(color: AppColors.border),
                  onDeleted: canRemove ? () => onRemove(v) : null,
                  deleteIcon:
                      canRemove ? const Icon(Icons.close, size: 16) : null,
                );
              }).toList(),
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('${tr('Error')}: $e', style: AppType.caption),
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _add(context),
              icon: const Icon(Icons.add, size: 18),
              label: Text(addTitle),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _add(BuildContext context) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(addTitle),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: lowercase
              ? TextCapitalization.none
              : TextCapitalization.words,
          decoration: InputDecoration(labelText: tr('Name'), hintText: addHint),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(tr('Add')),
          ),
        ],
      ),
    );
    final name = value?.trim() ?? '';
    if (name.isNotEmpty) await onAdd(name);
  }
}
