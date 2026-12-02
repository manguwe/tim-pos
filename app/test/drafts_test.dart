import 'package:flutter_test/flutter_test.dart';
import 'package:tim_pos/selling/drafts.dart';

import 'support/ffi_db.dart';

void main() {
  test('a sale can be put on hold, listed newest first, and removed', () async {
    final db = await openTestDb();
    var t = 1800000000000;
    var n = 0;
    final repo = DraftRepository(db: db, clock: () => t += 1000, idMaker: () => 'draft-${++n}');
    expect(await repo.count(), 0);
    await expectLater(repo.save(currency: 'USD', lines: const []), throwsArgumentError);
    final a = await repo.save(currency: 'USD', totalMinor: 350, lines: const [DraftLine(productId: 'p1', name: 'Bread', qtyMilli: 2000)]);
    final b = await repo.save(currency: 'ZWG', customerName: 'Mai Tino', lines: const [DraftLine(productId: 'p2', name: 'Rice', qtyMilli: 1500, discountMinor: 20)]);
    expect(await repo.count(), 2);
    final list = await repo.list();
    expect(list.map((d) => d.id), [b, a]);
    expect(list.first.customerName, 'Mai Tino');
    expect(list.first.lines.single.qtyMilli, 1500);
    expect(list.first.lines.single.discountMinor, 20);
    expect(list.last.totalMinor, 350);
    await repo.delete(a);
    expect((await repo.list()).single.id, b);
  });
}
