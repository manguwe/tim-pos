import 'dart:convert';

import '../core/uuid7.dart';
import '../data/sql_db.dart';

/// One line of a parked sale: only what is needed to rebuild it (the price is looked up again when it is resumed).
class DraftLine {
  const DraftLine({required this.productId, required this.name, required this.qtyMilli, this.discountMinor = 0});
  final String productId, name;
  final int qtyMilli, discountMinor;

  Map<String, Object?> toJson() => {'p': productId, 'n': name, 'q': qtyMilli, 'd': discountMinor};
  static DraftLine fromJson(Map<String, Object?> j) =>
      DraftLine(productId: j['p'] as String, name: (j['n'] as String?) ?? '', qtyMilli: (j['q'] as num).toInt(), discountMinor: ((j['d'] as num?) ?? 0).toInt());
}

/// A sale put on hold while the cashier serves someone else.
class DraftSale {
  const DraftSale({required this.id, required this.savedAt, required this.currency, required this.lines, this.customerId, this.customerName, this.label, this.totalMinor = 0});
  final String id;
  final int savedAt, totalMinor;
  final String currency;
  final List<DraftLine> lines;
  final String? customerId, customerName, label;

  int get itemCount => lines.length;

  Map<String, Object?> toJson() => {
        't': savedAt, 'c': currency, 'cid': customerId, 'cn': customerName, 'l': label, 'tot': totalMinor,
        'lines': [for (final x in lines) x.toJson()],
      };

  static DraftSale fromJson(String id, Map<String, Object?> j) => DraftSale(
        id: id,
        savedAt: (j['t'] as num).toInt(),
        currency: j['c'] as String,
        customerId: j['cid'] as String?,
        customerName: j['cn'] as String?,
        label: j['l'] as String?,
        totalMinor: ((j['tot'] as num?) ?? 0).toInt(),
        lines: [for (final x in (j['lines'] as List)) DraftLine.fromJson((x as Map).cast<String, Object?>())],
      );
}

/// Parked sales live on this phone only (device_state, never synced). A draft is not a sale: no stock moves and no receipt number is used until it is resumed and completed.
class DraftRepository {
  DraftRepository({required this.db, int Function()? clock, String Function()? idMaker})
      : _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch),
        _newId = idMaker ?? newId;

  final SqlDb db;
  final int Function() _clock;
  final String Function() _newId;

  static const _prefix = 'draft:';

  /// Parks a sale. Returns its id. A sale with no lines cannot be parked.
  Future<String> save({required String currency, required List<DraftLine> lines, int totalMinor = 0, String? customerId, String? customerName, String? label}) async {
    if (lines.isEmpty) throw ArgumentError('Nothing to save: the cart is empty.');
    final id = _newId();
    final d = DraftSale(id: id, savedAt: _clock(), currency: currency, lines: lines, customerId: customerId, customerName: customerName, label: label, totalMinor: totalMinor);
    await db.exec(
      'insert into device_state (key, value) values (?, ?) on conflict (key) do update set value = excluded.value',
      ['$_prefix$id', jsonEncode(d.toJson())],
    );
    return id;
  }

  /// Newest first.
  Future<List<DraftSale>> list() async {
    final rows = await db.query("select key, value from device_state where key like 'draft:%'");
    final out = <DraftSale>[];
    for (final r in rows) {
      try {
        out.add(DraftSale.fromJson((r['key'] as String).substring(_prefix.length), (jsonDecode(r['value'] as String) as Map).cast<String, Object?>()));
      } catch (_) {
        // a damaged draft is skipped rather than blocking the till
      }
    }
    out.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return out;
  }

  Future<int> count() async {
    final r = await db.query("select count(*) as n from device_state where key like 'draft:%'");
    return (r.first['n'] as num).toInt();
  }

  Future<void> delete(String id) => db.exec('delete from device_state where key = ?', ['$_prefix$id']);
}
