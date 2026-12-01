// shared/reference/layout.mjs ile AYNI kural. Doğrulama: layout.test.ts (resmi vektörler).
import type { SonarData } from './types';

export interface Block { id: string; order: number; cols: number; rows: number }
export interface Placement { id: string; col: number; row: number; cols: number; rows: number }
export interface FloorLayout { placements: Placement[]; overflow: string[]; oversize: string[] }

export function layoutFloor(
  floor: { plateCols: number; plateRows: number },
  blocks: Block[],
  gap = 1,
): FloorLayout {
  const sorted = [...blocks].sort(
    (a, b) => a.order - b.order || (a.id < b.id ? -1 : a.id > b.id ? 1 : 0),
  );
  const placements: Placement[] = [];
  const overflow: string[] = [];
  const oversize: string[] = [];
  let col = 0, row = 0, rowH = 0;
  for (const b of sorted) {
    if (b.cols > floor.plateCols || b.rows > floor.plateRows) { oversize.push(b.id); continue; }
    let c = col, r = row, rh = rowH;
    if (c + b.cols > floor.plateCols) { r = row + rowH + gap; c = 0; rh = 0; }
    if (r + b.rows > floor.plateRows) { overflow.push(b.id); continue; }
    placements.push({ id: b.id, col: c, row: r, cols: b.cols, rows: b.rows });
    col = c + b.cols + gap; row = r; rowH = Math.max(rh, b.rows);
  }
  return { placements, overflow, oversize };
}

export interface BuildingFloorLayout extends FloorLayout { floorId: string }

export function layoutBuilding(data: SonarData, gap = 1): BuildingFloorLayout[] {
  return [...data.floors].sort((a, b) => a.order - b.order).map((floor) => {
    const blocks: Block[] = [
      ...data.departments.filter((d) => d.floorId === floor.id)
        .map((d) => ({ id: d.id, order: d.order, cols: d.cols, rows: d.rows })),
      ...data.rooms.filter((r) => r.floorId === floor.id)
        .map((r) => ({ id: r.id, order: r.order, cols: r.cols, rows: r.rows })),
    ];
    return { floorId: floor.id, ...layoutFloor(floor, blocks, gap) };
  });
}
