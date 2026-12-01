// shared/tools/validate.mjs ile aynı mantık (tarayıcıda çalışır).
import Ajv2020 from 'ajv/dist/2020';
import addFormats from 'ajv-formats';
import schema from '@shared/schemas/sonar.schema.json';
import type { SonarData } from './types';

const ajv = new Ajv2020({ allErrors: true });
addFormats(ajv);
const check = ajv.compile(schema);

export function validateData(data: unknown): string[] {
  if (!check(data)) return (check.errors ?? []).map((e) => `${e.instancePath || '/'} ${e.message}`);
  const d = data as unknown as SonarData;
  const errors: string[] = [];
  const set = (a: { id: string }[]) => new Set(a.map((x) => x.id));
  const floors = set(d.floors), deps = set(d.departments), rooms = set(d.rooms), staff = set(d.staff);
  for (const [name, arr] of Object.entries({
    floors: d.floors, departments: d.departments, rooms: d.rooms,
    staff: d.staff, appLinks: d.appLinks, approvals: d.approvals,
  })) {
    const seen = new Set<string>();
    for (const x of arr) { if (seen.has(x.id)) errors.push(`${name}: tekrar eden id "${x.id}"`); seen.add(x.id); }
  }
  for (const x of d.departments) {
    if (!floors.has(x.floorId)) errors.push(`departman ${x.id}: bilinmeyen floorId`);
    if (x.managerId && !staff.has(x.managerId)) errors.push(`departman ${x.id}: bilinmeyen managerId`);
  }
  for (const x of d.rooms) if (!floors.has(x.floorId)) errors.push(`oda ${x.id}: bilinmeyen floorId`);
  for (const x of d.staff) {
    if (!deps.has(x.departmentId)) errors.push(`personel ${x.id}: bilinmeyen departmentId`);
    if (x.roomId && !rooms.has(x.roomId)) errors.push(`personel ${x.id}: bilinmeyen roomId`);
  }
  for (const x of d.appLinks) if (!deps.has(x.departmentId)) errors.push(`uygulama ${x.id}: bilinmeyen departmentId`);
  for (const x of d.approvals) if (!staff.has(x.requestedBy)) errors.push(`onay ${x.id}: bilinmeyen requestedBy`);
  return errors;
}
