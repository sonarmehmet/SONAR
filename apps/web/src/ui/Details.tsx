import type { SonarData } from '../core/types';
import { t } from '../core/l10n';
import type { Selection } from '../scene/BuildingScene';
import { SummaryView, type ReadDoc } from './SummaryView';

function openLaunch(url: string | undefined) {
  if (url && /^https?:\/\//i.test(url)) window.open(url, '_blank', 'noopener,noreferrer');
}

export function Details({ data, selection, readDoc }: { data: SonarData; selection: Selection | null; readDoc?: ReadDoc }) {
  if (!selection) return <p className="muted">{t('detail.select')}</p>;
  const dep = selection.kind === 'department' ? data.departments.find((d) => d.id === selection.id) : undefined;
  const room = selection.kind === 'room' ? data.rooms.find((r) => r.id === selection.id) : undefined;
  const item = dep ?? room;
  if (!item) return <p className="muted">{t('detail.select')}</p>;
  const floor = data.floors.find((f) => f.id === item.floorId);
  const staff = dep ? data.staff.filter((s) => s.departmentId === dep.id) : data.staff.filter((s) => s.roomId === room!.id);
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
              <span>{s.name}{s.title ? ` · ${s.title}` : ''}</span>
              <span className={`badge ${s.status}`}>{t(`kind.${s.kind}`)} · {t(`status.${s.status}`)}</span>
            </li>
          ))}
        </ul>
      )}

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
