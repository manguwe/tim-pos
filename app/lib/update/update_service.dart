import '../config.dart';
import '../sync/api_client.dart';

/// What the server says about the newest app release, compared with the build on this phone.
class AppUpdate {
  const AppUpdate({required this.available, required this.mustUpdate, this.version = '', this.notes = '', this.url = '', this.build = 0});
  final bool available, mustUpdate;
  final String version, notes, url;
  final int build;

  static const none = AppUpdate(available: false, mustUpdate: false);

  factory AppUpdate.fromJson(Map<String, dynamic> j) {
    final r = j['release'];
    final rel = r is Map ? r.cast<String, dynamic>() : const <String, dynamic>{};
    return AppUpdate(
      available: j['update_available'] == true,
      mustUpdate: j['must_update'] == true,
      version: (rel['version'] as String?) ?? '',
      notes: (rel['notes'] as String?) ?? '',
      url: (rel['apk_url'] as String?) ?? '',
      build: ((rel['build_number'] as num?) ?? 0).toInt(),
    );
  }
}

/// Asks the server whether a newer build exists. Never throws: with no signal there is simply nothing to show.
class UpdateService {
  UpdateService(this.api, {this.currentBuild = kBuildNumber});
  final ApiTransport api;
  final int currentBuild;

  Future<AppUpdate> check() async {
    try {
      final res = await api.send('GET', '/v1/app/update?build=$currentBuild');
      if (res.status != 200) return AppUpdate.none;
      return AppUpdate.fromJson(res.json);
    } on NetworkException {
      return AppUpdate.none;
    } catch (_) {
      return AppUpdate.none;
    }
  }
}
