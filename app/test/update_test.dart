import 'package:flutter_test/flutter_test.dart';
import 'package:tim_pos/sync/api_client.dart';
import 'package:tim_pos/update/update_service.dart';

class _Fake implements ApiTransport {
  _Fake(this.reply);
  final Object reply;
  String? lastPath;
  @override
  Future<ApiResponse> send(String method, String path, {Object? body, bool signedIn = true}) async {
    lastPath = path;
    if (reply is ApiResponse) return reply as ApiResponse;
    throw reply;
  }
}

void main() {
  test('a newer release is reported with its version, notes and link', () async {
    final api = _Fake(const ApiResponse(200, {
      'update_available': true,
      'must_update': false,
      'release': {'version': '1.4.0', 'build_number': 12, 'notes': 'Held sales and a simpler product screen', 'apk_url': 'https://example.com/tim-pos.apk'},
    }));
    final u = await UpdateService(api, currentBuild: 9).check();
    expect(api.lastPath, '/v1/app/update?build=9');
    expect(u.available, isTrue);
    expect(u.mustUpdate, isFalse);
    expect(u.version, '1.4.0');
    expect(u.url, 'https://example.com/tim-pos.apk');
  });

  test('an old phone below the minimum build must update', () async {
    final api = _Fake(const ApiResponse(200, {'update_available': true, 'must_update': true, 'release': {'version': '2.0.0', 'build_number': 20, 'apk_url': 'https://x.test/a.apk'}}));
    expect((await UpdateService(api, currentBuild: 3).check()).mustUpdate, isTrue);
  });

  test('no signal or a server error means nothing to show, never a crash', () async {
    expect((await UpdateService(_Fake(NetworkException('offline'))).check()).available, isFalse);
    expect((await UpdateService(_Fake(const ApiResponse(500, {}))).check()).available, isFalse);
    expect((await UpdateService(_Fake(const ApiResponse(200, {'update_available': false, 'must_update': false}))).check()).available, isFalse);
  });
}
