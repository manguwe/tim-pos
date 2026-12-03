import 'dart:convert';

import '../data/sql_db.dart';
import '../sync/api_client.dart';

class PlansError implements Exception {
  PlansError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// A plan a shop could be on, as the server lists it.
class PlanInfo {
  const PlanInfo({
    required this.name,
    required this.description,
    required this.monthlyMinor,
    required this.oneTimeMinor,
    required this.currency,
    required this.maxDevices,
    required this.maxBranches,
    required this.maxUsers,
    required this.features,
  });

  final String name, description, currency;
  final int monthlyMinor, oneTimeMinor, maxDevices, maxBranches, maxUsers;
  final List<String> features;

  factory PlanInfo.fromJson(Map<String, dynamic> j) => PlanInfo(
        name: j['name'] as String,
        description: (j['description'] as String?) ?? '',
        monthlyMinor: ((j['monthly_fee_minor'] as num?) ?? 0).toInt(),
        oneTimeMinor: ((j['one_time_fee_minor'] as num?) ?? 0).toInt(),
        currency: (j['currency'] as String?) ?? 'USD',
        maxDevices: ((j['max_devices'] as num?) ?? 1).toInt(),
        maxBranches: ((j['max_branches'] as num?) ?? 1).toInt(),
        maxUsers: ((j['max_users'] as num?) ?? 0).toInt(),
        features: [for (final f in (j['features'] as List? ?? const [])) f as String],
      );

  Map<String, Object?> toJson() => {
        'name': name, 'description': description, 'monthly_fee_minor': monthlyMinor, 'one_time_fee_minor': oneTimeMinor, 'currency': currency,
        'max_devices': maxDevices, 'max_branches': maxBranches, 'max_users': maxUsers, 'features': features,
      };

  /// "USD 25 a month", or "USD 12.50 a month".
  String get priceText {
    if (monthlyMinor <= 0) return 'Ask us for the price';
    final whole = monthlyMinor ~/ 100, cents = monthlyMinor % 100;
    final n = cents == 0 ? '$whole' : '$whole.${cents.toString().padLeft(2, '0')}';
    return '$currency $n a month';
  }
}

/// Plans listed by the server, with the last good copy kept on the phone so the screen still opens offline.
class PlansService {
  PlansService(this.api, this.db);
  final ApiTransport api;
  final SqlDb db;

  Future<List<PlanInfo>> cached() async {
    final r = await db.query("select value from device_state where key = 'plans_cache'");
    if (r.isEmpty) return [];
    try {
      return [for (final j in (jsonDecode(r.first['value'] as String) as List)) PlanInfo.fromJson((j as Map).cast<String, dynamic>())];
    } catch (_) {
      return [];
    }
  }

  Future<List<PlanInfo>> refresh() async {
    final ApiResponse res;
    try {
      res = await api.send('GET', '/v1/plans');
    } on NetworkException {
      throw PlansError('You need internet to see the latest plans.');
    }
    if (res.status != 200) throw PlansError('Could not get the plans (error ${res.status}).');
    final plans = [for (final j in (res.json['plans'] as List)) PlanInfo.fromJson((j as Map).cast<String, dynamic>())];
    await db.exec(
      "insert into device_state (key, value) values ('plans_cache', ?) on conflict (key) do update set value = excluded.value",
      [jsonEncode([for (final p in plans) p.toJson()])],
    );
    return plans;
  }
}

/// The message a shop sends to ask for a different plan.
String upgradeRequestText({required String shopName, required String? currentPlan, required String wantedPlan}) =>
    'Hello, I am from $shopName. ${currentPlan == null ? 'I would like to move to' : 'I am on the $currentPlan plan and would like to upgrade to'} the $wantedPlan plan. Please tell me how to pay.';
