// Resmi yerleşim vektörleri: shared/test-vectors/layout.json
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sonar_mobile/core/layout.dart';

void main() {
  final vectors = jsonDecode(File('../../shared/test-vectors/layout.json').readAsStringSync())
      as Map<String, dynamic>;
  final gap = (vectors['gap'] as num).toInt();

  for (final c in (vectors['cases'] as List).cast<Map<String, dynamic>>()) {
    test(c['name'] as String, () {
      final floor = c['floor'] as Map<String, dynamic>;
      final blocks = [
        for (final b in (c['blocks'] as List).cast<Map<String, dynamic>>())
          Block(
            id: b['id'] as String,
            order: (b['order'] as num).toInt(),
            cols: (b['cols'] as num).toInt(),
            rows: (b['rows'] as num).toInt(),
          ),
      ];
      final out = layoutPlate(
        'f',
        (floor['plateCols'] as num).toInt(),
        (floor['plateRows'] as num).toInt(),
        blocks,
        gap: gap,
      );
      final exp = c['expected'] as Map<String, dynamic>;
      expect(
        [
          for (final p in out.placements) {'id': p.id, 'col': p.col, 'row': p.row, 'cols': p.cols, 'rows': p.rows},
        ],
        exp['placements'],
      );
      expect(out.overflow, (exp['overflow'] as List).cast<String>());
      expect(out.oversize, (exp['oversize'] as List).cast<String>());
    });
  }
}
