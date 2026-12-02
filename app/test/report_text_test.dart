import 'package:flutter_test/flutter_test.dart';
import 'package:tim_pos/reports/report_repository.dart';
import 'package:tim_pos/share/report_text.dart';

void main() {
  test('the shared report names the shop and its figures', () {
    final s = SalesSummary(
      baseCurrency: 'USD', byCurrency: const [], sales: 12, returns: 0, revenueMinor: 45050, taxMinor: 0,
      costMinor: 30000, profitMinor: 15050, linesWithoutCost: 1, averageSaleMinor: 3754, openLayby: const [],
    );
    final p = ProductRow('p1', 'Bread')..revenueMinor = 9000;
    final t = reportText(shopName: 'Tendai Shop', periodLabel: 'Today', summary: s, top: [p]);
    expect(t, contains('Tendai Shop: Today report'));
    expect(t, contains('Revenue: USD 450.50'));
    expect(t, contains('Profit: USD 150.50 (some items have no cost set)'));
    expect(t, contains('Top: Bread (USD 90.00)'));
  });
  soldItemsTests();
}

void soldItemsTests() {
  test('the sold-items list has quantity, selling price, cost and profit, and quotes names with commas', () {
    final rice = ProductRow('p1', 'Rice, 2kg')..qtyMilli = 12000..revenueMinor = 3600..costMinor = 2000..profitMinor = 1600;
    final none = ProductRow('p2', 'Sugar');
    expect(averagePriceMinor(rice), 300);
    expect(averagePriceMinor(none), 0);
    final csv = soldItemsCsv([rice]);
    expect(csv.split('\n').first, 'Product,Quantity sold,Selling price each,Sales total,Cost,Profit');
    expect(csv.split('\n')[1], '"Rice, 2kg",12,3.00,36.00,20.00,16.00');
    final t = soldItemsText(shopName: 'Tendai Shop', periodLabel: 'Today', currency: 'USD', rows: [rice]);
    expect(t, contains('Rice, 2kg: 12 x USD 3.00 = USD 36.00 (profit USD 16.00)'));
    expect(t, contains('Total: USD 36.00, profit USD 16.00'));
  });
}
