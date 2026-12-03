import { useState } from 'react';
import type { SonarData, StaffStatus, StaffKind } from '../core/types';
import { makeId, type Store } from '../core/store';
import { t } from '../core/l10n';
import type { Selection } from '../scene/BuildingScene';
import { SummaryView, type ReadDoc } from './SummaryView';

function openLaunch(url: string | undefined) {
  if (url && /^https?:\/\//i.test(url)) window.open(url, '_blank', 'noopener,noreferrer');
}

const STATUSES: StaffStatus[] = ['idle', 'working', 'waiting', 'error'];

export function Details({ data, store, selection, readDoc }: { data: SonarData; store: Store; selection: Selection | null; readDoc?: ReadDoc }) {
  const [name, setName] = useState('');
  const [kind, setKind] = useState<StaffKind>('human');
  const [err, setErr] = useState<string | null>(null);
  if (!selection) return <p className="muted">{t('detail.select')}</p>;
  const dep = selection.kind === 'department' ? data.departments.find((d) => d.id === selection.id) : undefined;
  const room = selection.kind === 'room' ? data.rooms.find((r) => r.id === selection.id) : undefined;
  const item = dep ?? room;
  if (!item) return <p className="muted">{t('detail.select')}</p>;
  const floor = data.floors.find((f) => f.id === item.floorId);
  const staff = dep ? data.staff.filter((s) => s.departmentId === dep.id) : data.staff.filter((s) => s.roomId === room!.id);
  const departmentId = dep ? dep.id : data.staff.find((s) => s.roomId === room!.id)?.departmentId ?? data.departments.find((d) => d.floorId === room!.floorId)?.id;
  const setStatus = (id: string, status: StaffStatus) => {
    const cur = data.staff.find((x) => x.id === id);
    if (cur) setErr(store.upsert('staff', { ...cur, status }));
  };
  const addStaff = () => {
    if (!name.trim()) { setErr('err.name_required'); return; }
    if (!departmentId) { setErr('err.need_department'); return; }
    const e = store.upsert('staff', {
      id: makeId('kisi'), name: name.trim(), kind, departmentId, ...(room ? { roomId: room.id } : {}), status: 'idle',
    });
    setErr(e); if (!e) setName('');
  };
  const apps = dep ? data.appLinks.filter((a) => a.departmentId === dep.id) : [];

  return (
    <div className="details">
      <h3>{item.name}</h3>
      <p className="muted">
        {room ? `${t(`room.type.${room.type}`)} · ` : ''}{t('detail.floor')}: {floor?.name ?? '—'}
      </p>
      {dep?.description && <p>{dep.description}</p>}

      <h4>{t('detail.staff')}</h4>
      {staff.length === 0 ? <p className="muted">{t('detail.none')}</p> : (
        <ul className="list">
          {staff.map((s) => (
            <li key={s.id}>
              <span><i className={`dot ${s.status}`} />{s.name}{s.title ? ` · ${s.title}` : ''}<small className="muted"> · {t(`kind.${s.kind}`)}</small></span>
              <select className="status-select" value={s.status} aria-label={t('field.status')} onChange={(e) => setStatus(s.id, e.target.value as StaffStatus)}>
                {STATUSES.map((v) => <option key={v} value={v}>{t(`status.${v}`)}</option>)}
              </select>
            </li>
          ))}
        </ul>
      )}

      <div className="quick">
        <input value={name} placeholder={t('quick.name_hint')} onChange={(e) => setName(e.target.value)} onKeyDown={(e) => { if (e.key === 'Enter') addStaff(); }} />
        <select value={kind} onChange={(e) => setKind(e.target.value as StaffKind)}>
          <option value="human">{t('kind.human')}</option><option value="ai">{t('kind.ai')}</option>
        </select>
        <button className="primary" onClick={addStaff}>{t('quick.add_staff')}</button>
      </div>
      {err && <p className="error small" role="alert">{t(err)}</p>}

      {dep && (<>
        <h4>{t('detail.apps')}</h4>
        {apps.length === 0 ? <p className="muted">{t('detail.none')}</p> : (
          <ul className="list">
            {apps.map((a) => (
              <li key={a.id}>
                <span>{a.name}<small className="muted"> · {t(`level.${a.level}`)}</small></span>
                {a.level === 'launch' && a.launchUrl && <button className="primary" onClick={() => openLaunch(a.launchUrl)}>{t('btn.open')}</button>}
                {a.level === 'summary' && <SummaryView appId={a.id} path={a.summaryEndpoint} readDoc={readDoc} />}
              </li>
            ))}
          </ul>
        )}
      </>)}
    </div>
  );
}
