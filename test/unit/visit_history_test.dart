import 'package:flutter_test/flutter_test.dart';
import 'package:loopin/core/config/visit_history.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('only an enabled release shows onboarding to a new guest', () async {
    SharedPreferences.setMockInitialValues({});
    expect(
      await VisitHistory.shouldShowOnboarding(
        enabled: false,
        hasSession: false,
      ),
      isFalse,
    );
    expect(
      await VisitHistory.shouldShowOnboarding(enabled: true, hasSession: true),
      isFalse,
    );
    expect(
      await VisitHistory.shouldShowOnboarding(enabled: true, hasSession: false),
      isTrue,
    );
    await VisitHistory.recordVisit();
    expect(
      await VisitHistory.shouldShowOnboarding(enabled: true, hasSession: false),
      isFalse,
    );
  });

  test('records a visit once and preserves existing preferences', () async {
    SharedPreferences.setMockInitialValues({'existing-session': 'retained'});
    final preferences = await SharedPreferences.getInstance();

    expect(await VisitHistory.hasVisited(), isFalse);
    await VisitHistory.recordVisit();
    await preferences.reload();
    expect(await VisitHistory.hasVisited(), isTrue);
    await VisitHistory.recordVisit();

    expect(preferences.getString('existing-session'), 'retained');
    expect(preferences.getKeys(), {'existing-session', 'loopin.has_visited'});
  });
}
