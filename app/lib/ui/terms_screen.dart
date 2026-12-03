import 'package:flutter/material.dart';

/// Plain-language terms for using TIM-POS. Needs no sign-in and works offline.
class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  static const version = 'Version 1, December 2026';

  static const sections = <(String, String)>[
    ('About these terms', 'TIM-POS is a point-of-sale app built and supplied by Anotida Manguwe (timtiml), called "we" here. When you activate or use the app you agree to these terms.'),
    ('Your licence', 'We give your shop the right to use TIM-POS on the number of phones, branches and staff in your plan. The licence is for your shop only. Do not share your licence key, copy the app, sell it on, or try to take it apart.'),
    ('Free trial', 'A new shop can try TIM-POS free for 10 days, once. When the trial ends the app locks until you subscribe. Your sales and data are kept safe while it is locked.'),
    ('Plans and payment', 'Plan prices are shown on the My plan screen and can change. You pay in advance for the period we agree, using a payment method we agree. Your licence is extended after we receive your payment. A price change does not affect a period you have already paid for.'),
    ('Upgrading or changing plan', 'You can ask for a higher plan at any time from My plan. After you pay, we move your shop to the new plan. The new features and limits reach your phones the next time they connect to the internet. Your end date stays the same unless we agree otherwise. A lower plan can have fewer features, phones or staff.'),
    ('When your licence ends', 'When your licence ends you get a short grace period, as shown in the app. After that the app locks. Nothing is deleted. Renew with us, then connect to the internet to unlock.'),
    ('Your data', 'Your shop data belongs to you. It is stored encrypted on your phone and sent to our server when you are online, so it is backed up and your reports and owner dashboard work. We keep daily backups and do not sell your data. Keep your PIN private: you are responsible for what is done with it. Do not uninstall the app or clear its data before your sales have been sent.'),
    ('Team AI and other online features', 'Team AI and live exchange rates need internet. When you use Team AI, your question, any photo you send and a short summary of your shop are sent to an AI provider to be answered. AI answers can be wrong, so check them before you act. Live exchange rates are only a guide: the rate you set in the app is the one used on your sales.'),
    ('Tax and receipts', 'You are responsible for the tax and legal duties of your business. Receipts made by the app are not tax-authority fiscal receipts unless we tell you that fiscal receipting is available and switched on for your shop.'),
    ('Help', 'Contact us on WhatsApp from the Help and contact screen. Tell us your shop name and what you were doing. We do our best to answer quickly but cannot promise a reply time.'),
    ('Availability and responsibility', 'TIM-POS sells without internet, but we cannot promise the server, internet or mobile networks will always work. To the extent the law allows, we are not responsible for lost profit or losses caused by a lost or damaged phone, a forgotten PIN, power or network failures, wrong prices entered by your staff, or not following these terms.'),
    ('Stopping', 'You can stop using TIM-POS at any time. We can suspend a licence for non-payment or if these terms are broken.'),
    ('Changes to these terms', 'We may update these terms. The version and date are shown below. If you keep using the app after a change, you accept the new terms.'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Terms and conditions')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          for (var i = 0; i < sections.length; i++) ...[
            Text('${i + 1}. ${sections[i].$1}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(sections[i].$2, style: const TextStyle(height: 1.4)),
            const SizedBox(height: 18),
          ],
          Text(version, style: TextStyle(color: Theme.of(context).hintColor)),
        ]),
      );
}
