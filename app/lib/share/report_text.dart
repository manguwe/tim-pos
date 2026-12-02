import '../reports/report_repository.dart';

String _m(int minor, String cur) => '$cur ${(minor / 100).toStringAsFixed(2)}';

/// A short report that can be sent by WhatsApp. Same facts as the owner's server report message.
String reportText({
  required String shopName,
  required String periodLabel,
  required SalesSummary summary,
  required List<ProductRow> top,
}) {
  final c = summary.baseCurrency;
  final lines = <String>[
    '$shopName: $periodLabel report',
    'Sales: ${summary.sales}',
    'Revenue: ${_m(summary.revenueMinor, c)}',
    'Profit: ${_m(summary.profitMinor, c)}${summary.linesWithoutCost > 0 ? ' (some items have no cost set)' : ''}',
  ];
  if (top.isNotEmpty) {
    lines.add('Top: ${top.take(3).map((p) => '${p.name} (${_m(p.revenueMinor, c)})').join(', ')}');
  }
  return lines.join('\n');
}

String _qtyText(int milli) => milli % 1000 == 0 ? '${milli ~/ 1000}' : (milli / 1000).toStringAsFixed(3).replaceFirst(RegExp(r'0+$'), '');
String _plain(int minor) => (minor / 100).toStringAsFixed(2);

/// Average selling price of one unit (revenue / quantity), in minor units; 0 when nothing net was sold.
int averagePriceMinor(ProductRow p) => p.qtyMilli <= 0 ? 0 : (p.revenueMinor * 1000 / p.qtyMilli).round();

String _csvCell(String s) => s.contains(RegExp(r'[",\n]')) ? '"${s.replaceAll('"', '""')}"' : s;

/// Everything sold in the period, one line per product, for taking stock. Opens in Excel or Google Sheets.
String soldItemsCsv(List<ProductRow> rows) {
  final out = <String>['Product,Quantity sold,Selling price each,Sales total,Cost,Profit'];
  for (final p in rows) {
    out.add([
      _csvCell(p.name), _qtyText(p.qtyMilli), _plain(averagePriceMinor(p)), _plain(p.revenueMinor), _plain(p.costMinor), _plain(p.profitMinor),
    ].join(','));
  }
  return out.join('\n');
}

/// The same list as a WhatsApp message.
String soldItemsText({required String shopName, required String periodLabel, required String currency, required List<ProductRow> rows}) {
  final lines = <String>['$shopName: items sold, $periodLabel'];
  var revenue = 0, profit = 0;
  for (final p in rows) {
    revenue += p.revenueMinor;
    profit += p.profitMinor;
    lines.add('${p.name}: ${_qtyText(p.qtyMilli)} x ${_m(averagePriceMinor(p), currency)} = ${_m(p.revenueMinor, currency)} (profit ${_m(p.profitMinor, currency)})');
  }
  lines.add('Total: ${_m(revenue, currency)}, profit ${_m(profit, currency)}');
  return lines.join('\n');
}
