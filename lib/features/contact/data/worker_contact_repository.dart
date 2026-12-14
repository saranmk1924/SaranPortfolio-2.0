import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show kIsWeb;

import '../../../shared/network/connection_status.dart' as connection;

import '../domain/contact_repository.dart';
import '../../../shared/widgets/turnstile_stub.dart'
    if (dart.library.js_interop) '../../../shared/widgets/turnstile_web.dart'
    as turnstile;

class WorkerContactRepository implements ContactRepository {
  static const _retryLater =
      'We couldn’t confirm your submission. Try again later or use the contact details below.';

  const WorkerContactRepository(
    this.endpoint, {
    this.createClient = http.Client.new,
    this.isOnline = _browserOnline,
  });

  final Uri? endpoint;
  final http.Client Function() createClient;
  final bool Function() isOnline;
  static bool _browserOnline() => connection.isBrowserOnline;
  static const _offline =
      'No internet connection. Please reconnect and try again. Your message is still here.';

  @override
  bool get isConfigured => endpoint != null;

  @override
  Future<void> send(ContactMessage message, String key) async {
    final url = endpoint;
    if (url == null) {
      throw const ContactFailure('Email sending is not configured.');
    }
    if (!isOnline()) throw const ContactFailure(_offline);
    final turnstileToken = await turnstile.getTurnstileToken();
    if (!isOnline()) throw const ContactFailure(_offline);
    if (kIsWeb && (turnstileToken == null || turnstileToken.isEmpty)) {
      throw const ContactFailure(
        'Security verification could not complete. Please allow the security check, disable blockers for this page, and retry.',
      );
    }
    final client = createClient();
    try {
      final response = await client
          .post(
            url,
            headers: {'content-type': 'application/json'},
            body: jsonEncode({
              'name': message.name,
              'email': message.email,
              'subject': message.subject,
              'message': message.message,
              'key': key,
              if (turnstileToken != null && turnstileToken.isNotEmpty)
                'cf-turnstile-response': turnstileToken,
            }),
          )
          .timeout(const Duration(seconds: 14));
      if (response.statusCode == 429) {
        throw const ContactFailure(_retryLater);
      }
      if (response.statusCode == 409) {
        throw const ContactFailure(
          'The previous attempt is still being checked. Please retry shortly.',
        );
      }
      if (response.statusCode == 503) {
        String? code;
        try {
          final data = jsonDecode(response.body);
          if (data is Map<String, dynamic> && data['code'] is String) {
            code = data['code'] as String;
          }
        } on FormatException {
          // Fall through to the generic failure for unexpected server content.
        }
        final detail = switch (code) {
          'email_delivery_unknown' => 'Delivery could not be confirmed. Check your inbox before retrying to avoid a duplicate message.',
          'email_capacity' => _retryLater,
          'email_form_setup' => 'The contact service is not ready. The portfolio owner needs to check the Formspree form verification and settings.',
          'email_test_recipient' => 'The test sender can only deliver to the email used for the Resend account. Check the recipient setting.',
          'email_sender_unverified' => 'The sender domain is not verified. Check the sender setting in Resend.',
          'email_credentials' => 'The email service credentials were rejected. Check the server API key.',
          'email_not_configured' => 'The server email configuration is incomplete. Check the selected provider settings.',
          'email_provider_connection' => 'The server could not connect to the email provider. Check the Worker terminal for a connection failure.',
          'email_provider_timeout' =>
            'The email provider timed out. Retry the same message shortly.',
          'email_provider_rejected' => 'The email provider rejected this message. Please try again later or contact the portfolio owner.',
          'email_unavailable' => 'The email service failed before acceptance. Check the Worker terminal for contact_delivery_failed.',
          _ => null,
        };
        if (detail != null) throw ContactFailure(detail);
      }
      if (response.statusCode != 202) {
        throw const ContactFailure(
          'Could not confirm delivery. Your message is still here; you can retry.',
        );
      }
    } on TimeoutException {
      if (!isOnline()) throw const ContactFailure(_offline);
      throw const ContactFailure(
        'Delivery could not be confirmed. Check your inbox before retrying to avoid a duplicate message.',
      );
    } on http.ClientException {
      if (!isOnline()) throw const ContactFailure(_offline);
      throw const ContactFailure(
        'Connection interrupted. Delivery is unconfirmed; check before retrying to avoid a duplicate.',
      );
    } finally {
      client.close();
      turnstile.refreshTurnstile();
    }
  }
}
