import '../utils/validators.dart';

class PublicReleaseConfig {
  const PublicReleaseConfig({
    this.origin = '',
    this.operator = '',
    this.privacyEmail = '',
    this.accountDeletionEmail = '',
    this.abuseEmail = '',
  });

  static const current = PublicReleaseConfig(
    origin: String.fromEnvironment('LOOPIN_PUBLIC_ORIGIN'),
    operator: String.fromEnvironment('LOOPIN_PUBLIC_OPERATOR'),
    privacyEmail: String.fromEnvironment('LOOPIN_PRIVACY_EMAIL'),
    accountDeletionEmail: String.fromEnvironment(
      'LOOPIN_ACCOUNT_DELETION_EMAIL',
    ),
    abuseEmail: String.fromEnvironment('LOOPIN_ABUSE_EMAIL'),
  );

  final String origin;
  final String operator;
  final String privacyEmail;
  final String accountDeletionEmail;
  final String abuseEmail;

  String? get operatorName => operator.trim().isEmpty ? null : operator.trim();
  Uri? get privacyPolicy => _publicPage('/privacy');
  Uri? get accountDeletion => _publicPage('/delete-account');
  Uri? get reportAbuse => _publicPage('/report-abuse');
  Uri? get privacyContact => _emailAddress(privacyEmail);
  Uri? get accountDeletionContact => _emailAddress(accountDeletionEmail);
  Uri? get abuseContact => _emailAddress(abuseEmail);

  Uri? _publicPage(String path) {
    final uri = Uri.tryParse(origin.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      return null;
    }
    return uri.replace(path: path);
  }

  Uri? _emailAddress(String value) {
    final email = value.trim();
    return Validators.validateEmail(email) == null
        ? Uri(scheme: 'mailto', path: email)
        : null;
  }
}
