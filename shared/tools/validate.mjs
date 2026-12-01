// Kullanım: node shared/tools/validate.mjs <veri.json>
// Şema doğrulaması + referans bütünlüğü (floorId, departmentId, roomId vb. gerçekten var mı).
import { readFileSync } from 'node:fs';
import Ajv2020 from 'ajv/dist/2020.js';
import addFormats from 'ajv-formats';

const schema = JSON.parse(
  readFileSync(new URL('../schemas/sonar.schema.json', import.meta.url), 'utf8'),
);

export function validate(data) {
  const ajv = new Ajv2020({ allErrors: true });
  addFormats(ajv);
  const check = ajv.compile(schema);
  const errors = [];
  if (!check(data)) {
    for (const e of check.errors) errors.push(`${e.instancePath || '/'} ${e.message}`);
    return errors;
  }
  const ids = (arr) => new Set(arr.map((x) => x.id));
  const floors = ids(data.floors);
  const deps = ids(data.departments);
  const rooms = ids(data.rooms);
  const staff = ids(data.staff);

  for (const [name, arr] of Object.entries({
    floors: data.floors, departments: data.departments, rooms: data.rooms,
    staff: data.staff, appLinks: data.appLinks, approvals: data.approvals,
  })) {
    const seen = new Set();
    for (const x of arr) {
      if (seen.has(x.id)) errors.push(`${name}: tekrar eden id "${x.id}"`);
      seen.add(x.id);
    }
  }
  for (const d of data.departments) {
    if (!floors.has(d.floorId)) errors.push(`departman ${d.id}: bilinmeyen floorId "${d.floorId}"`);
    if (d.managerId && !staff.has(d.managerId)) errors.push(`departman ${d.id}: bilinmeyen managerId`);
  }
  for (const r of data.rooms) {
    if (!floors.has(r.floorId)) errors.push(`oda ${r.id}: bilinmeyen floorId "${r.floorId}"`);
  }
  for (const s of data.staff) {
    if (!deps.has(s.departmentId)) errors.push(`personel ${s.id}: bilinmeyen departmentId`);
    if (s.roomId && !rooms.has(s.roomId)) errors.push(`personel ${s.id}: bilinmeyen roomId`);
  }
  for (const a of data.appLinks) {
    if (!deps.has(a.departmentId)) errors.push(`uygulama ${a.id}: bilinmeyen departmentId`);
  }
  for (const p of data.approvals) {
    if (!staff.has(p.requestedBy)) errors.push(`onay ${p.id}: bilinmeyen requestedBy`);
  }
  return errors;
}

if (import.meta.url === `file://${process.argv[1]}`) {
  const file = process.argv[2];
  if (!file) { console.error('Kullanım: node validate.mjs <veri.json>'); process.exit(2); }
  const errs = validate(JSON.parse(readFileSync(file, 'utf8')));
  if (errs.length) { console.error(errs.join('\n')); process.exit(1); }
  console.log('GECERLI');
}
