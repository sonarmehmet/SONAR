// 2D kat planı (docs/01 K2): yerleşim kuralından çıkan placements çizilir.
import 'package:flutter/material.dart';

import '../core/layout.dart';
import '../core/models.dart';
import '../core/tokens.dart';

class FloorPlan extends StatelessWidget {
  const FloorPlan({
    super.key,
    required this.floor,
    required this.layout,
    required this.data,
    this.selectedId,
    this.onSelect,
  });

  final Floor floor;
  final FloorLayout layout;
  final SonarData data;
  final String? selectedId;
  final ValueChanged<String>? onSelect;

  String _nameOf(String id) {
    for (final d in data.departments) {
      if (d.id == id) return d.name;
    }
    for (final r in data.rooms) {
      if (r.id == id) return r.name;
    }
    return id;
  }

  bool _isRoom(String id) => data.rooms.any((r) => r.id == id);

  @override
  Widget build(BuildContext context) {
    final tk = Tokens.instance;
    return AspectRatio(
      aspectRatio: floor.plateCols / floor.plateRows,
      child: LayoutBuilder(
        builder: (context, box) {
          final cw = box.maxWidth / floor.plateCols;
          final ch = box.maxHeight / floor.plateRows;
          return Container(
            decoration: BoxDecoration(
              color: tk.color('slab'),
              border: Border.all(color: tk.color('line')),
              borderRadius: BorderRadius.circular(tk.radiusSm),
            ),
            child: Stack(
              children: [
                for (final p in layout.placements)
                  Positioned(
                    left: p.col * cw,
                    top: p.row * ch,
                    width: p.cols * cw,
                    height: p.rows * ch,
                    child: Padding(
                      padding: const EdgeInsets.all(1),
                      child: GestureDetector(
                        onTap: onSelect == null ? null : () => onSelect!(p.id),
                        child: Container(
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: tk.color(_isRoom(p.id) ? 'blockRoom' : 'block'),
                            borderRadius: BorderRadius.circular(tk.radiusSm / 2),
                            border: Border.all(
                              color: selectedId == p.id ? tk.color('accent') : tk.color('line'),
                              width: selectedId == p.id ? 2 : 1,
                            ),
                          ),
                          child: Text(
                            _nameOf(p.id),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: tk.color('text'), fontSize: 11),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
