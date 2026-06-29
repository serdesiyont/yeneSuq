import 'dart:convert';

import 'package:http/http.dart' as http;

import 'backup_config.dart';
import 'table_exporter.dart';

class GmailException implements Exception {
  final String message;
  GmailException(this.message);
  @override
  String toString() => 'GmailException: $message';
}

/// Minimal Gmail API client: exchanges a stored refresh token for an access
/// token, then sends a MIME message (with attachments) via
/// `users.messages.send`. No SMTP — direct REST calls only.
class GmailClient {
  final BackupConfig config;
  final http.Client _http;

  GmailClient(this.config, {http.Client? httpClient})
      : _http = httpClient ?? http.Client();

  static final Uri _tokenUri = Uri.parse('https://oauth2.googleapis.com/token');
  static final Uri _sendUri = Uri.parse(
    'https://gmail.googleapis.com/gmail/v1/users/me/messages/send',
  );

  Future<String> _accessToken() async {
    final body = {
      'client_id': config.clientId,
      'refresh_token': config.refreshToken,
      'grant_type': 'refresh_token',
    };
    if (config.clientSecret.isNotEmpty) {
      body['client_secret'] = config.clientSecret;
    }
    final res = await _http.post(_tokenUri, body: body);
    if (res.statusCode != 200) {
      throw GmailException('token exchange failed (${res.statusCode}): ${res.body}');
    }
    final token = (jsonDecode(res.body) as Map)['access_token'] as String?;
    if (token == null || token.isEmpty) {
      throw GmailException('no access_token in response');
    }
    return token;
  }

  Future<void> send({
    required List<String> to,
    required String subject,
    required String htmlBody,
    List<Attachment> attachments = const [],
  }) async {
    if (to.isEmpty) throw GmailException('no recipients configured');
    final token = await _accessToken();
    final raw = _buildRawMessage(
      to: to,
      subject: subject,
      htmlBody: htmlBody,
      attachments: attachments,
    );
    final res = await _http.post(
      _sendUri,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'raw': raw}),
    );
    if (res.statusCode != 200) {
      throw GmailException('send failed (${res.statusCode}): ${res.body}');
    }
  }

  /// Builds an RFC 2822 multipart/mixed message and base64url-encodes it as
  /// Gmail's `raw` field expects. Every part is base64 so the assembled
  /// message is pure ASCII regardless of UTF-8 content.
  String _buildRawMessage({
    required List<String> to,
    required String subject,
    required String htmlBody,
    required List<Attachment> attachments,
  }) {
    const boundary = 'judah_boundary_b3a1f5c9';
    final b = StringBuffer();

    String b64(List<int> bytes) {
      final encoded = base64.encode(bytes);
      // Wrap at 76 chars per MIME convention.
      final lines = <String>[];
      for (var i = 0; i < encoded.length; i += 76) {
        lines.add(encoded.substring(i, i + 76 > encoded.length ? encoded.length : i + 76));
      }
      return lines.join('\r\n');
    }

    b.write('To: ${to.join(', ')}\r\n');
    b.write('Subject: $subject\r\n');
    b.write('MIME-Version: 1.0\r\n');
    b.write('Content-Type: multipart/mixed; boundary="$boundary"\r\n\r\n');

    // HTML body part.
    b.write('--$boundary\r\n');
    b.write('Content-Type: text/html; charset="utf-8"\r\n');
    b.write('Content-Transfer-Encoding: base64\r\n\r\n');
    b.write(b64(utf8.encode(htmlBody)));
    b.write('\r\n');

    // Attachment parts.
    for (final a in attachments) {
      b.write('--$boundary\r\n');
      b.write('Content-Type: ${a.mimeType}; name="${a.filename}"\r\n');
      b.write('Content-Disposition: attachment; filename="${a.filename}"\r\n');
      b.write('Content-Transfer-Encoding: base64\r\n\r\n');
      b.write(b64(a.bytes));
      b.write('\r\n');
    }

    b.write('--$boundary--');

    return base64Url.encode(ascii.encode(b.toString()));
  }

  void close() => _http.close();
}
