// Bina yerleşim kuralı — shared/reference/layout.mjs'in birebir Dart portu (docs/02).
// Doğrulama: shared/test-vectors/layout.json (test/layout_test.dart).
import 'dart:math' as math;

import 'models.dart';

class Block {
  const Block({required this.id, required this.order, required this.cols, required this.rows});

  final String id;
  final int order;
  final int cols;
  final int rows;
}

class Placement {
  const Placement({
    required this.id,
    required this.col,
    required this.row,
    required this.cols,
    required this.rows,
  });

  final String id;
  final int col;
  final int row;
  final int cols;
  final int rows;
}

class FloorLayout {
  const FloorLayout({
    required this.floorId,
    required this.placements,
    required this.overflow,
    required this.oversize,
  });

  final String floorId;
  final List<Placement> placements;
  final List<String> overflow;
  final List<String> oversize;
}

/// Raf yerleştirme: önce `order`, eşitse `id`; soldan sağa, bloklar arası [gap] hücre koridor.
/// Sığmazsa alt satır; plakadan büyük -> oversize; yeni satır da sığmazsa -> overflow.
FloorLayout layoutFloor(
  Floor floor,
  List<Block> blocks, {
  int gap = 1,
}) =>
    layoutPlate(floor.id, floor.plateCols, floor.plateRows, blocks, gap: gap);

FloorLayout layoutPlate(
  String floorId,
  int plateCols,
  int plateRows,
  List<Block> blocks, {
  int gap = 1,
}) {
  final sorted = [...blocks]..sort((a, b) {
      final byOrder = a.order.compareTo(b.order);
      return byOrder != 0 ? byOrder : a.id.compareTo(b.id);
    });
  final placements = <Placement>[];
  final overflow = <String>[];
  final oversize = <String>[];
  var col = 0;
  var row = 0;
  var rowH = 0;

  for (final b in sorted) {
    if (b.cols > plateCols || b.rows > plateRows) {
      oversize.add(b.id);
      continue;
    }
    var c = col;
    var r = row;
    var rh = rowH;
    if (c + b.cols > plateCols) {
      r = row + rowH + gap;
      c = 0;
      rh = 0;
    }
    if (r + b.rows > plateRows) {
      overflow.add(b.id);
      continue;
    }
    placements.add(Placement(id: b.id, col: c, row: r, cols: b.cols, rows: b.rows));
    col = c + b.cols + gap;
    row = r;
    rowH = math.max(rh, b.rows);
  }
  return FloorLayout(
    floorId: floorId,
    placements: placements,
    overflow: overflow,
    oversize: oversize,
  );
}

/// Tüm binayı kat sırasına göre (0 zemin, negatif bodrum) yerleştirir.
List<FloorLayout> layoutBuilding(SonarData data, {int gap = 1}) {
  final floors = [...data.floors]..sort((a, b) => a.order.compareTo(b.order));
  return floors.map((floor) {
    final blocks = <Block>[
      ...data.departments
          .where((d) => d.floorId == floor.id)
          .map((d) => Block(id: d.id, order: d.order, cols: d.cols, rows: d.rows)),
      ...data.rooms
          .where((r) => r.floorId == floor.id)
          .map((r) => Block(id: r.id, order: r.order, cols: r.cols, rows: r.rows)),
    ];
    return layoutFloor(floor, blocks, gap: gap);
  }).toList();
}
