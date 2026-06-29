import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/primary_button.dart';
import '../application/backup_providers.dart';
import '../data/backup_config.dart';
import '../data/send_log_repository.dart';

class BackupSettingsScreen extends ConsumerStatefulWidget {
  const BackupSettingsScreen({super.key});

  @override
  ConsumerState<BackupSettingsScreen> createState() =>
      _BackupSettingsScreenState();
}

class _BackupSettingsScreenState extends ConsumerState<BackupSettingsScreen> {
  final _controller = TextEditingController();
  bool _enabled = true;
  bool _initialised = false;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final emails = BackupConfig.parseRecipients(_controller.text);
    final settings = ref.read(backupSettingsRepoProvider);
    await settings.setRecipients(emails);
    await settings.setEnabled(_enabled);
    ref.invalidate(backupStatusProvider);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Backup settings saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final statusAsync = ref.watch(backupStatusProvider);

    return Scaffold(
      appBar: AppBar(title: Text('Automated backup', style: AppType.h2)),
      body: statusAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (status) {
          if (!_initialised) {
            _controller.text = status.recipients.join(', ');
            _enabled = status.enabled;
            _initialised = true;
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (!status.hasCredentials) _credentialsWarning(),
              _scheduleCard(),
              const SizedBox(height: 20),
              Text('Recipients', style: AppType.title),
              const SizedBox(height: 6),
              Text(
                'Where the daily summary and weekly backup are emailed. '
                'Separate multiple addresses with commas.',
                style: AppType.caption.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _controller,
                keyboardType: TextInputType.emailAddress,
                minLines: 1,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'owner@example.com, accountant@example.com',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 18),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: AppColors.primary,
                title: Text('Send backups automatically', style: AppType.bodyStrong),
                subtitle: Text(
                  'Runs once a day in the background when online.',
                  style: AppType.caption.copyWith(color: AppColors.textMuted),
                ),
                value: _enabled,
                onChanged: (v) => setState(() => _enabled = v),
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                label: 'Save',
                icon: Icons.save_outlined,
                loading: _saving,
                onPressed: _save,
              ),
              const SizedBox(height: 28),
              Text('Status', style: AppType.title),
              const SizedBox(height: 8),
              _statusRow('Last daily summary', status.lastDaily),
              _statusRow('Last full backup', status.lastWeekly),
            ],
          );
        },
      ),
    );
  }

  Widget _credentialsWarning() => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.dangerBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.danger),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Gmail credentials are missing from the app\'s .env file, so '
                'emails cannot be sent yet. Add MAIL_GOOGLE_CLIENT_ID and '
                'MAIL_GOOGLE_REFRESH_TOKEN and rebuild.',
                style: AppType.caption.copyWith(color: AppColors.textBody),
              ),
            ),
          ],
        ),
      );

  Widget _scheduleCard() => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primaryTint,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.schedule, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text('How it works', style: AppType.bodyStrong),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '• Daily: a summary of the previous day plus all-time totals.\n'
              '• Weekly: a full database backup (judah.db + CSV per table).\n'
              '• If the phone is offline at send time, it retries later — a '
              'missed day is filled in and nothing is sent twice.',
              style: AppType.caption.copyWith(color: AppColors.textBody, height: 1.5),
            ),
          ],
        ),
      );

  Widget _statusRow(String label, SendLogEntry? entry) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppType.body.copyWith(color: AppColors.textMuted)),
            Text(
              entry == null
                  ? 'never'
                  : '${Dates.pretty(entry.sentAt)}  (${entry.periodKey})',
              style: AppType.bodyStrong,
            ),
          ],
        ),
      );
}
