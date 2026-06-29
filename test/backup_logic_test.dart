import 'package:flutter_test/flutter_test.dart';
import 'package:judah/features/backup/application/backup_service.dart';
import 'package:judah/features/backup/data/backup_config.dart';

void main() {
  group('BackupConfig.parseRecipients', () {
    test('splits on commas and strips quotes', () {
      expect(
        BackupConfig.parseRecipients('"a@b.com, c@d.com"'),
        ['a@b.com', 'c@d.com'],
      );
    });

    test('handles whitespace/semicolon separators and ignores non-emails', () {
      expect(
        BackupConfig.parseRecipients('a@b.com; nonsense  e@f.com'),
        ['a@b.com', 'e@f.com'],
      );
    });

    test('empty input yields empty list', () {
      expect(BackupConfig.parseRecipients(''), isEmpty);
    });
  });

  group('BackupService.dayKey', () {
    test('zero-pads to yyyy-MM-dd', () {
      expect(BackupService.dayKey(DateTime(2026, 6, 3)), '2026-06-03');
    });
  });

  group('BackupService.isoWeekKey', () {
    test('matches known ISO-8601 weeks (incl. year-boundary cases)', () {
      expect(BackupService.isoWeekKey(DateTime(2026, 1, 1)), '2026-W01');
      expect(BackupService.isoWeekKey(DateTime(2024, 12, 30)), '2025-W01');
      expect(BackupService.isoWeekKey(DateTime(2023, 1, 1)), '2022-W52');
    });
  });
}
