typedef ContactMessage = ({
  String name,
  String email,
  String subject,
  String message,
});

abstract interface class ContactRepository {
  bool get isConfigured;

  Future<void> send(ContactMessage message, String key);
}

class ContactFailure implements Exception {
  const ContactFailure(this.message);

  final String message;
}

abstract final class ContactLimits {
  static const name = 100;
  static const email = 254;
  static const subject = 120;
  static const message = 1500;

  static final _emailPattern = RegExp(
    r'^[^\s@,;<>]+@[^\s@,;<>]+\.[^\s@,;<>]+$',
  );
  static final _headerControl = RegExp(r'[\x00-\x1f\x7f]');

  static String? validate(
    String? value,
    int max, {
    bool email = false,
    bool multiline = false,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Required';
    if (trimmed.length > max) return 'Use up to $max characters.';
    if ((!multiline && _headerControl.hasMatch(value!)) ||
        trimmed.contains('\u0000')) {
      return 'Remove unsupported characters.';
    }
    if (email && !_emailPattern.hasMatch(trimmed)) {
      return 'Enter a valid email address.';
    }
    return null;
  }
}
