import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import '../settings/app_prefs.dart';
import 'theme.dart';

class _Step {
  const _Step(this.icon, this.title, this.body);
  final IconData icon;
  final String title, body;
}

const _steps = <_Step>[
  _Step(Icons.waving_hand_outlined, 'Welcome to TIM-POS', 'This short guide shows you what to do first. It takes one minute. You can open it again any time from Help and contact.'),
  _Step(Icons.category_outlined, '1. Set up your groups', 'Open Departments and add groups for your products, for example Groceries or Accessories. This makes finding products fast.'),
  _Step(Icons.inventory_2_outlined, '2. Add your products', 'Open Products. Give each one a name, a selling price and what it cost you. Cost matters: it is how the app works out your profit.'),
  _Step(Icons.local_shipping_outlined, '3. Put in your stock', 'Open a product and use "New delivery? Add stock". Type how many you bought and the total you paid, for example 12 for \$20. The app works out what one costs.'),
  _Step(Icons.badge_outlined, '4. Add your staff', 'Open Staff and add each cashier with their own PIN. Never share a PIN. Then you can see who sold what.'),
  _Step(Icons.point_of_sale, '5. Make a sale', 'Tap Start selling. Search or scan a product, tap it to add it, then Complete and take the payment. Print the receipt or send it on WhatsApp.'),
  _Step(Icons.pause_circle_outline, 'Another customer arrives?', 'Tap the pause button on the till to hold the sale. Serve the next person, then open Held sales to bring the first one back.'),
  _Step(Icons.bar_chart_outlined, '6. End of the day', 'Open Sales reports to see sales and profit. The Items sold tab lists everything sold, to help you count stock. Then do the Cash-up.'),
  _Step(Icons.cloud_sync_outlined, 'Keep it safe', 'You can sell without internet. Connect at least once a day so your sales are backed up. Do not uninstall the app or clear its data.'),
];

/// Opens the guide. Marks it as seen when the person finishes or skips it, so it only appears by itself the first time.
Future<void> showWelcomeGuide(BuildContext context) async {
  await Navigator.of(context).push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => const WelcomeGuideScreen()));
  await AppPrefs.instance.setGuideSeen();
}

/// A few swipeable pages that tell a new user what to do first.
class WelcomeGuideScreen extends StatefulWidget {
  const WelcomeGuideScreen({super.key});
  @override
  State<WelcomeGuideScreen> createState() => _WelcomeGuideScreenState();
}

class _WelcomeGuideScreenState extends State<WelcomeGuideScreen> {
  final _page = PageController();
  int _i = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  bool get _last => _i == _steps.length - 1;

  void _next() {
    if (_last) {
      Navigator.of(context).pop();
    } else {
      _page.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(_last ? '' : tr('Skip'))),
          ),
          Expanded(
            child: PageView.builder(
              controller: _page,
              itemCount: _steps.length,
              onPageChanged: (v) => setState(() => _i = v),
              itemBuilder: (_, i) {
                final s = _steps[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    CircleAvatar(radius: 48, backgroundColor: Brand.teal.withAlpha(38), child: Icon(s.icon, size: 48, color: Brand.teal)),
                    const SizedBox(height: 28),
                    Text(tr(s.title), textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 14),
                    Text(tr(s.body), textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, height: 1.4)),
                  ]),
                );
              },
            ),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var k = 0; k < _steps.length; k++)
              Container(
                margin: const EdgeInsets.all(4),
                width: k == _i ? 18 : 8,
                height: 8,
                decoration: BoxDecoration(color: k == _i ? Brand.teal : Colors.black26, borderRadius: BorderRadius.circular(4)),
              ),
          ]),
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(width: double.infinity, child: FilledButton(onPressed: _next, child: Text(_last ? tr('Got it, start') : tr('Next')))),
          ),
        ]),
      ),
    );
  }
}
