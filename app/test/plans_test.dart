import 'package:flutter_test/flutter_test.dart';
import 'package:tim_pos/plans/plans_service.dart';
import 'package:tim_pos/sync/api_client.dart';
import 'package:tim_pos/ui/terms_screen.dart';

import 'support/ffi_db.dart';

class _Fake implements ApiTransport {
  _Fake(this.reply);
  final Object reply;
  @override
  Future<ApiResponse> send(String method, String path, {Object? body, bool signedIn = true}) async {
    if (reply is ApiResponse) return reply as ApiResponse;
    throw reply;
  }
}

void main() {
  const body = {
    'plans': [
      {'name': 'Starter', 'description': 'One phone', 'monthly_fee_minor': 1500, 'one_time_fee_minor': 0, 'currency': 'USD', 'max_devices': 1, 'max_branches': 1, 'max_users': 2, 'features': []},
      {'name': 'Premium', 'description': '', 'monthly_fee_minor': 5050, 'one_time_fee_minor': 0, 'currency': 'USD', 'max_devices': 8, 'max_branches': 3, 'max_users': 0, 'features': ['ai']},
    ],
  };

  test('plans are listed, priced in plain words, and kept for offline use', () async {
    final db = await openTestDb();
    final ok = PlansService(_Fake(const ApiResponse(200, body)), db);
    expect(await ok.cached(), isEmpty);
    final plans = await ok.refresh();
    expect(plans.map((p) => p.name), ['Starter', 'Premium']);
    expect(plans.first.priceText, 'USD 15 a month');
    expect(plans.last.priceText, 'USD 50.50 a month');
    expect((await ok.cached()).last.features, ['ai']);
    final off = PlansService(_Fake(NetworkException('no signal')), db);
    await expectLater(off.refresh(), throwsA(isA<PlansError>()));
    expect((await off.cached()).length, 2);
  });

  test('the upgrade message names the shop and both plans', () {
    final t = upgradeRequestText(shopName: 'Mbare Mini Market', currentPlan: 'Starter', wantedPlan: 'Standard');
    expect(t, contains('Mbare Mini Market'));
    expect(t, contains('Starter'));
    expect(t, contains('upgrade to the Standard plan'));
    expect(upgradeRequestText(shopName: 'X', currentPlan: null, wantedPlan: 'Premium'), contains('move to the Premium plan'));
  });

  test('the terms cover the main topics', () {
    final titles = TermsScreen.sections.map((s) => s.$1).join('|');
    for (final k in ['Free trial', 'Plans and payment', 'Upgrading', 'Your data']) {
      expect(titles, contains(k));
    }
  });
}
