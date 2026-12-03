import { makeId } from '../core/store';
import type { Collection, SonarData } from '../core/types';

export type Tab = 'floor' | 'department' | 'room' | 'staff' | 'app';

export interface FieldDef {
  key: string; labelKey: string; type: 'text' | 'number' | 'select';
  options?: { value: string; label: string }[]; optional?: boolean; min?: number; max?: number;
}

export interface TabDef {
  collection: Collection;
  prefix: string;
  fields: FieldDef[];
  defaults: () => Record<string, string>;
  label: (it: Record<string, unknown>) => string;
  items: () => Record<string, unknown>[];
  needs?: 'err.need_floor' | 'err.need_department';
}

type L = (k: string) => string;

export function tabDef(tab: Tab, data: SonarData, t: L): TabDef {
  const floorOpts = [...data.floors].sort((a, b) => a.order - b.order).map((f) => ({ value: f.id, label: f.name }));
  const depOpts = data.departments.map((d) => ({ value: d.id, label: d.name }));
  const nextOrder = (n: number) => String(n + 1);
  switch (tab) {
    case 'floor': return {
      collection: 'floors', prefix: 'kat',
      fields: [
        { key: 'name', labelKey: 'field.name', type: 'text' },
        { key: 'order', labelKey: 'field.order', type: 'number', min: -20, max: 200 },
        { key: 'plateCols', labelKey: 'field.plate_cols', type: 'number', min: 1, max: 64 },
        { key: 'plateRows', labelKey: 'field.plate_rows', type: 'number', min: 1, max: 64 },
      ],
      defaults: () => {
        const top = data.floors.length ? Math.max(...data.floors.map((f) => f.order)) + 1 : 0;
        return { name: top === 0 ? 'Zemin' : `${top}. Kat`, order: String(top), plateCols: '16', plateRows: '10' };
      },
      label: (it) => String(it.name), items: () => [...data.floors].sort((a, b) => a.order - b.order) as unknown as Record<string, unknown>[],
    };
    case 'department': return {
      collection: 'departments', prefix: 'dep', needs: 'err.need_floor',
      fields: [
        { key: 'name', labelKey: 'field.name', type: 'text' },
        { key: 'floorId', labelKey: 'field.floor', type: 'select', options: floorOpts },
        { key: 'order', labelKey: 'field.order', type: 'number', min: 0, max: 999 },
        { key: 'cols', labelKey: 'field.cols', type: 'number', min: 1, max: 64 },
        { key: 'rows', labelKey: 'field.rows', type: 'number', min: 1, max: 64 },
        { key: 'description', labelKey: 'field.description', type: 'text', optional: true },
      ],
      defaults: () => ({ name: '', floorId: floorOpts[0]?.value ?? '', order: nextOrder(data.departments.length), cols: '4', rows: '3', description: '' }),
      label: (it) => String(it.name), items: () => data.departments as unknown as Record<string, unknown>[],
    };
    case 'room': return {
      collection: 'rooms', prefix: 'oda', needs: 'err.need_floor',
      fields: [
        { key: 'name', labelKey: 'field.name', type: 'text' },
        { key: 'type', labelKey: 'field.type', type: 'select',
          options: ['reception', 'openOffice', 'executive', 'meeting', 'lounge', 'training', 'rnd', 'controlCenter', 'server', 'other']
            .map((v) => ({ value: v, label: t(`room.type.${v}`) })) },
        { key: 'floorId', labelKey: 'field.floor', type: 'select', options: floorOpts },
        { key: 'order', labelKey: 'field.order', type: 'number', min: 0, max: 999 },
        { key: 'cols', labelKey: 'field.cols', type: 'number', min: 1, max: 64 },
        { key: 'rows', labelKey: 'field.rows', type: 'number', min: 1, max: 64 },
      ],
      defaults: () => ({ name: '', type: 'meeting', floorId: floorOpts[0]?.value ?? '', order: nextOrder(data.rooms.length), cols: '4', rows: '3' }),
      label: (it) => String(it.name), items: () => data.rooms as unknown as Record<string, unknown>[],
    };
    case 'staff': return {
      collection: 'staff', prefix: 'kisi', needs: 'err.need_department',
      fields: [
        { key: 'name', labelKey: 'field.name', type: 'text' },
        { key: 'kind', labelKey: 'field.kind', type: 'select', options: [{ value: 'human', label: t('kind.human') }, { value: 'ai', label: t('kind.ai') }] },
        { key: 'title', labelKey: 'field.title', type: 'text', optional: true },
        { key: 'departmentId', labelKey: 'field.department', type: 'select', options: depOpts },
        { key: 'status', labelKey: 'field.status', type: 'select',
          options: ['idle', 'working', 'waiting', 'error'].map((v) => ({ value: v, label: t(`status.${v}`) })) },
        { key: 'provider', labelKey: 'field.provider', type: 'text', optional: true },
        { key: 'model', labelKey: 'field.model', type: 'text', optional: true },
      ],
      defaults: () => ({ name: '', kind: 'ai', title: '', departmentId: depOpts[0]?.value ?? '', status: 'idle', provider: '', model: '' }),
      label: (it) => String(it.name), items: () => data.staff as unknown as Record<string, unknown>[],
    };
    case 'app': return {
      collection: 'appLinks', prefix: 'app', needs: 'err.need_department',
      fields: [
        { key: 'name', labelKey: 'field.name', type: 'text' },
        { key: 'departmentId', labelKey: 'field.department', type: 'select', options: depOpts },
        { key: 'level', labelKey: 'field.level', type: 'select',
          options: ['launch', 'summary', 'action'].map((v) => ({ value: v, label: t(`level.${v}`) })) },
        { key: 'launchUrl', labelKey: 'field.url', type: 'text', optional: true },
      ],
      defaults: () => ({ name: '', departmentId: depOpts[0]?.value ?? '', level: 'launch', launchUrl: '' }),
      label: (it) => String(it.name), items: () => data.appLinks as unknown as Record<string, unknown>[],
    };
  }
}

/** Form değerlerinden tipli kayıt üretir. Hata anahtarı veya kayıt döner. */
/**
 * Form değerlerinden kayıt üretir. Düzenlemede `existing` verilir: formda olmayan alanlar (roomId, tools,
 * managerId, summaryEndpoint ...) KORUNUR; boş bırakılan isteğe bağlı form alanları kaldırılır.
 */
export function buildItem(
  def: TabDef,
  values: Record<string, string>,
  id: string | null,
  existing?: Record<string, unknown>,
): { error: string } | { item: Record<string, unknown> } {
  const item: Record<string, unknown> = { ...existing, id: id ?? makeId(def.prefix) };
  for (const f of def.fields) {
    const raw = (values[f.key] ?? '').trim();
    if (f.type === 'number') {
      const n = raw === '' ? NaN : Number(raw);
      if (!Number.isInteger(n) || (f.min !== undefined && n < f.min) || (f.max !== undefined && n > f.max))
        return { error: 'err.import_invalid' };
      item[f.key] = n;
    } else if (raw === '') {
      if (!f.optional) return { error: f.key === 'name' ? 'err.name_required' : 'err.import_invalid' };
      delete item[f.key];
    } else item[f.key] = raw;
  }
  if (def.collection === 'appLinks' && item.level === 'launch' && item.launchUrl && !/^https?:\/\//i.test(String(item.launchUrl)))
    return { error: 'err.launch_url' };
  if (def.collection === 'appLinks' && item.level !== 'launch') {
    // summary/action henüz uygulanmadı; adres yalnız başlatma için.
    delete item.launchUrl;
  }
  return { item };
}
