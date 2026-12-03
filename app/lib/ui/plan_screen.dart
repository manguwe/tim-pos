import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../plans/plans_service.dart';
import '../share/whatsapp.dart';
import 'theme.dart';

/// Shows the shop's plan and what the other plans offer, and lets the owner ask for an upgrade by WhatsApp.
class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key, required this.controller});
  final AppController controller;
  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  /// The number upgrade requests go to (WhatsApp).
  static const requestNumber = '+263774348204';

  List<PlanInfo> _plans = [];
  bool _loading = true;
  String? _note;

  AppController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final svc = c.plansService();
    if (svc == null) {
      setState(() => _loading = false);
      return;
    }
    final cached = await svc.cached();
    if (mounted) setState(() { _plans = cached; _loading = cached.isEmpty; });
    try {
      final fresh = await svc.refresh();
      if (mounted) setState(() { _plans = fresh; _note = null; });
    } on PlansError catch (e) {
      if (mounted) setState(() => _note = _plans.isEmpty ? e.message : 'Showing the plans from the last time you were online.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static const _featureLabels = {
    'customers': 'Customer accounts, credit and laybys',
    'purchasing': 'Suppliers and buying',
    'ai': 'Team AI assistant',
  };

  String _date(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${d.day} ${m[d.month - 1]} ${d.year}';
  }

  Widget _planCard(PlanInfo p, PlanInfo? current, String? currentName) {
    final isCurrent = p.name == currentName;
    final higher = current == null || p.monthlyMinor > current.monthlyMinor;
    final feats = [for (final f in p.features) if (_featureLabels.containsKey(f)) _featureLabels[f]!];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: isCurrent ? Brand.teal : Theme.of(context).dividerColor, width: isCurrent ? 2 : 1)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(p.name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
            if (isCurrent) const Chip(label: Text('Your plan'), visualDensity: VisualDensity.compact),
          ]),
          Text(p.priceText, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Brand.teal)),
          if (p.description.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(p.description)),
          const SizedBox(height: 8),
          Text('${p.maxDevices} phone(s), ${p.maxBranches} branch(es), ${p.maxUsers == 0 ? 'any number of staff' : '${p.maxUsers} staff'}'),
          for (final f in feats) Padding(padding: const EdgeInsets.only(top: 4), child: Row(children: [const Icon(Icons.check, size: 18, color: Brand.green), const SizedBox(width: 6), Expanded(child: Text(f))])),
          if (!isCurrent && higher) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.upgrade),
                label: Text('Upgrade to ${p.name}'),
                onPressed: () {
                  final text = upgradeRequestText(shopName: c.licence.payload?.shopName ?? 'my shop', currentPlan: currentName, wantedPlan: p.name);
                  openOrCopy(context, whatsappLink(text, phone: requestNumber), text);
                },
              ),
            ),
          ],
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lic = c.licence.payload;
    final currentName = lic?.plan;
    final current = _plans.where((p) => p.name == currentName).firstOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('My plan')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          if (lic != null)
            Card(
              color: Brand.teal.withAlpha(30),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(lic.shopName, style: const TextStyle(fontSize: 13)),
                  Text(lic.trial ? 'Free trial' : (currentName ?? 'No plan set'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('${lic.trial ? 'Trial ends' : 'Paid until'} ${_date(lic.expiresAt)}'),
                  Text('${lic.maxDevices} phone(s), ${lic.maxBranches} branch(es), ${lic.maxUsers == 0 ? 'any number of staff' : '${lic.maxUsers} staff'}'),
                ]),
              ),
            ),
          const SizedBox(height: 16),
          Text(lic != null && lic.trial ? 'Choose a plan to carry on' : 'Plans', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (_loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),
          if (_note != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(_note!, style: TextStyle(color: Theme.of(context).hintColor))),
          for (final p in _plans) _planCard(p, current, currentName),
          const SizedBox(height: 8),
          Text('Tap Upgrade to send us a WhatsApp message. After you pay, we move your shop to the new plan, and your phones update the next time they connect to the internet.', style: TextStyle(color: Theme.of(context).hintColor, fontSize: 13)),
          const SizedBox(height: 40),
        ]),
      ),
    );
  }
}
