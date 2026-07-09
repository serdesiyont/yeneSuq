import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/units.dart';
import '../application/settings_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unitsAsync = ref.watch(unitsProvider);

    return Scaffold(
      appBar: AppBar(title: Text('Settings', style: AppType.h1)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Measurement Units', style: AppType.h2),
                const SizedBox(height: 4),
                Text(
                  'Units you can use when adding, selling or crediting a '
                  'product — e.g. kg, cm, cm2, litre.',
                  style: AppType.caption,
                ),
                const SizedBox(height: 16),
                unitsAsync.when(
                  data: (units) => _UnitChips(units: units),
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text('Error: $e', style: AppType.caption),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => _addUnit(context, ref),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add unit'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _addUnit(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add unit'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.none,
          decoration: const InputDecoration(
            labelText: 'Unit',
            hintText: 'e.g. cm, cm2, litre',
          ),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    final unit = value?.trim() ?? '';
    if (unit.isNotEmpty) {
      await ref.read(unitsProvider.notifier).add(unit);
    }
  }
}

class _UnitChips extends ConsumerWidget {
  final List<String> units;
  const _UnitChips({required this.units});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: units.map((u) {
        final removable = u != Units.base;
        return Chip(
          label: Text(Units.label(u)),
          backgroundColor: AppColors.surface2,
          side: BorderSide(color: AppColors.border),
          onDeleted: removable
              ? () => ref.read(unitsProvider.notifier).remove(u)
              : null,
          deleteIcon: removable ? const Icon(Icons.close, size: 16) : null,
        );
      }).toList(),
    );
  }
}
