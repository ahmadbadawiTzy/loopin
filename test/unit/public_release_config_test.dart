import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/core/config/public_release_config.dart';

void main() {
  test(
    'unconfigured release exposes no public endpoint or operator identity',
    () {
      const config = PublicReleaseConfig();
      expect(config.privacyPolicy, isNull);
      expect(config.accountDeletion, isNull);
      expect(config.reportAbuse, isNull);
      expect(config.operatorName, isNull);
      expect(config.privacyContact, isNull);
    },
  );

  test('accepts a configured HTTPS origin and rejects unsafe variants', () {
    const config = PublicReleaseConfig(
      origin: 'https://loopin.test/',
      operator: 'Operator uji',
      privacyEmail: 'privacy@loopin.test',
    );
    expect(config.privacyPolicy, Uri.parse('https://loopin.test/privacy'));
    expect(
      config.accountDeletion,
      Uri.parse('https://loopin.test/delete-account'),
    );
    expect(config.reportAbuse, Uri.parse('https://loopin.test/report-abuse'));
    expect(config.operatorName, 'Operator uji');
    expect(config.privacyContact, Uri.parse('mailto:privacy@loopin.test'));
    for (final origin in [
      'http://loopin.test',
      'https://foo@loopin.test',
      'https://loopin.test/path',
      'https://loopin.test/?debug=1',
    ]) {
      expect(PublicReleaseConfig(origin: origin).privacyPolicy, isNull);
    }
  });
}
