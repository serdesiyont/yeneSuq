import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Gmail OAuth credentials + default recipients, read from the bundled `.env`.
///
/// Keys match the user's existing `.env`:
///   MAIL_GOOGLE_CLIENT_ID / _SECRET / _REFRESH_TOKEN, RECIEVER_MAIL_ADDRESSES
class BackupConfig {
  final String clientId;
  final String clientSecret;
  final String refreshToken;
  final List<String> defaultRecipients;

  const BackupConfig({
    required this.clientId,
    required this.clientSecret,
    required this.refreshToken,
    required this.defaultRecipients,
  });

  /// True when we have enough to attempt an OAuth token exchange.
  bool get hasCredentials => clientId.isNotEmpty && refreshToken.isNotEmpty;

  factory BackupConfig.fromEnv() {
    String v(String k) => (dotenv.maybeGet(k) ?? '').trim();
    return BackupConfig(
      clientId: v('MAIL_GOOGLE_CLIENT_ID'),
      clientSecret: v('MAIL_GOOGLE_CLIENT_SECRET'),
      refreshToken: v('MAIL_GOOGLE_REFRESH_TOKEN'),
      defaultRecipients: parseRecipients(v('RECIEVER_MAIL_ADDRESSES')),
    );
  }

  /// Splits a recipient string on commas / whitespace / semicolons and strips
  /// surrounding quotes, e.g. `"a@b.com, c@d.com"` -> [a@b.com, c@d.com].
  static List<String> parseRecipients(String raw) {
    final cleaned = raw.replaceAll('"', '').replaceAll("'", '');
    return cleaned
        .split(RegExp(r'[\s,;]+'))
        .map((e) => e.trim())
        .where((e) => e.contains('@'))
        .toList();
  }
}
