import { useEffect, useState } from 'react';
import type { SonarData } from '../core/types';
import type { Store } from '../core/store';
import { t } from '../core/l10n';
import { buildItem, tabDef, type Tab } from './entities';

const TABS: Tab[] = ['floor', 'department', 'room', 'staff', 'app'];

export function Editor({ data, store }: { data: SonarData; store: Store }) {
  const [tab, setTab] = useState<Tab>('floor');
  const def = tabDef(tab, data, t);
  const [editingId, setEditingId] = useState<string | null>(null);
  const [values, setValues] = useState<Record<string, string>>(() => def.defaults());
  const [error, setError] = useState<string | null>(null);

  // Sekme değişince formu sıfırla.
  useEffect(() => { setEditingId(null); setValues(tabDef(tab, data, t).defaults()); setError(null); }, [tab]);
  // Veri değişince (ekleme sonrası vb.) düzenleme yoksa varsayılanları GÜNCEL veriden yeniden hesapla
  // (ör. bir sonraki katın adı/sırası). Düzenleme sürerken kullanıcının girdisine dokunma.
  useEffect(() => { if (editingId === null) setValues(tabDef(tab, data, t).defaults()); }, [data]);

  const reset = () => { setEditingId(null); setValues(def.defaults()); setError(null); };

  const submit = (e: React.FormEvent) => {
    e.preventDefault();
    if (def.needs === 'err.need_floor' && data.floors.length === 0) { setError(def.needs); return; }
    if (def.needs === 'err.need_department' && data.departments.length === 0) { setError(def.needs); return; }
    const existing = editingId ? def.items().find((x) => x.id === editingId) : undefined;
    const built = buildItem(def, values, editingId, existing);
    if ('error' in built) { setError(built.error); return; }
    const err = store.upsert(def.collection, built.item as { id: string });
    if (err) { setError(err); return; }
    reset();
  };

  const edit = (it: Record<string, unknown>) => {
    const v: Record<string, string> = {};
    for (const f of def.fields) v[f.key] = it[f.key] === undefined ? '' : String(it[f.key]);
    setEditingId(String(it.id)); setValues(v); setError(null);
  };

  const remove = (id: string) => {
    if (!window.confirm(t('confirm.remove'))) return;
    const err = store.remove(def.collection, id);
    setError(err);
    if (!err && editingId === id) reset();
  };

  const missing = def.needs === 'err.need_floor' ? data.floors.length === 0
    : def.needs === 'err.need_department' ? data.departments.length === 0 : false;

  return (
    <div className="editor">
      <div className="tabs" role="tablist">
        {TABS.map((k) => (
          <button key={k} role="tab" aria-selected={tab === k} className={tab === k ? 'on' : ''} onClick={() => setTab(k)}>
            {t(`tab.${k}`)}
          </button>
        ))}
      </div>

      {missing && <p className="notice">{t(def.needs!)}</p>}

      <form onSubmit={submit} className="form">
        {def.fields.map((f) => (
          <label key={f.key}>
            <span>{t(f.labelKey)}</span>
            {f.type === 'select' ? (
              <select value={values[f.key] ?? ''} onChange={(e) => setValues({ ...values, [f.key]: e.target.value })}>
                {f.options!.map((o) => <option key={o.value} value={o.value}>{o.label}</option>)}
              </select>
            ) : (
              <input
                type={f.type} value={values[f.key] ?? ''} min={f.min} max={f.max}
                inputMode={f.type === 'number' ? 'numeric' : undefined}
                onChange={(e) => setValues({ ...values, [f.key]: e.target.value })}
              />
            )}
          </label>
        ))}
        {error && <p className="error" role="alert">{t(error)}</p>}
        <div className="row">
          <button type="submit" className="primary" disabled={missing}>{editingId ? t('btn.save') : t('btn.add')}</button>
          {editingId && <button type="button" onClick={reset}>{t('btn.cancel')}</button>}
        </div>
      </form>

      <ul className="list">
        {def.items().map((it) => (
          <li key={String(it.id)}>
            <span>{def.label(it)}</span>
            <span className="row">
              <button onClick={() => edit(it)}>{t('btn.edit')}</button>
              <button className="danger" onClick={() => remove(String(it.id))}>{t('btn.remove')}</button>
            </span>
          </li>
        ))}
      </ul>
    </div>
  );
}
