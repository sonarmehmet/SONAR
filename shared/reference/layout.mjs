// SONAR referans bina yerleşimi (v0.2.0)
// Veri -> kat planı. Mobil (Dart) ve web (TS) bu kuralı BİREBİR uygular;
// doğrulama: shared/test-vectors/layout.json
//
// Kural (raf yerleştirme):
//  1. Bloklar (departman + oda) önce `order`, eşitse `id` sırasına dizilir.
//  2. Soldan sağa yerleşir; her blok arasında `gap` hücre koridor kalır.
//  3. Sığmazsa yeni satıra geçilir: satır üstü = önceki satırın üstü + en yüksek blok + gap.
//  4. Plakadan büyük blok -> `oversize`. Yeni satır da sığmazsa -> `overflow` (durum değişmez).

export function layoutFloor(floor, blocks, gap = 1) {
  const sorted = [...blocks].sort(
    (a, b) => a.order - b.order || (a.id < b.id ? -1 : a.id > b.id ? 1 : 0),
  );
  const placements = [];
  const overflow = [];
  const oversize = [];
  let col = 0;
  let row = 0;
  let rowH = 0;

  for (const b of sorted) {
    if (b.cols > floor.plateCols || b.rows > floor.plateRows) {
      oversize.push(b.id);
      continue;
    }
    let c = col;
    let r = row;
    let rh = rowH;
    if (c + b.cols > floor.plateCols) {
      r = row + rowH + gap;
      c = 0;
      rh = 0;
    }
    if (r + b.rows > floor.plateRows) {
      overflow.push(b.id);
      continue;
    }
    placements.push({ id: b.id, col: c, row: r, cols: b.cols, rows: b.rows });
    col = c + b.cols + gap;
    row = r;
    rowH = Math.max(rh, b.rows);
  }
  return { placements, overflow, oversize };
}

// Tüm binayı kat sırasına göre (0 zemin, negatif bodrum) yerleştirir.
export function layoutBuilding(data, gap = 1) {
  const floors = [...data.floors].sort((a, b) => a.order - b.order);
  return floors.map((floor) => {
    const blocks = [
      ...data.departments
        .filter((d) => d.floorId === floor.id)
        .map((d) => ({ id: d.id, order: d.order, cols: d.cols, rows: d.rows })),
      ...data.rooms
        .filter((r) => r.floorId === floor.id)
        .map((r) => ({ id: r.id, order: r.order, cols: r.cols, rows: r.rows })),
    ];
    return { floorId: floor.id, ...layoutFloor(floor, blocks, gap) };
  });
}
