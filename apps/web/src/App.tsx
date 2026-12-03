import { useEffect, useMemo, useRef, useState, useSyncExternalStore } from 'react';
import type { Store } from './core/store';
import type { SyncStatus } from './core/sync';
import { layoutBuilding } from './core/layout';
import { makeId } from './core/store';
import { t } from './core/l10n';
import { BuildingScene, type Quality, type Selection } from './scene/BuildingScene';
import { Editor } from './ui/Editor';
import { Details } from './ui/Details';
import { Approvals } from './ui/Approvals';
import type { ReadDoc } from './ui/SummaryView';

function loadQuality(): Quality {
  try { return localStorage.getItem('sonar.quality') === 'low' ? 'low' : 'high'; } catch { return 'high'; }
}

export default function App({ store, onSignOut, readDoc }: { store: Store; onSignOut?: () => void; readDoc?: ReadDoc }) {
  const data = useSyncExternalStore(store.subscribe, store.getSnapshot);
  const ready = true; // depo, App'e verilmeden önce yüklenmiş olur (Root/CloudGate)
  const [syncStatus, setSyncStatus] = useState<SyncStatus>(() => store.adapter.status?.() ?? 'idle');
  const [online, setOnline] = useState(() => (typeof navigator === 'undefined' ? true : navigator.onLine));
  const [selection, setSelection] = useState<Selection | null>(null);
  const [focusFloorId, setFocusFloorId] = useState<string | null>(null);
  const [quality, setQuality] = useState<Quality>(loadQuality);
  const [resetSignal, setResetSignal] = useState(0);
  const [panel, setPanel] = useState<'details' | 'editor' | 'approvals'>('details');
  const [importErrors, setImportErrors] = useState<string[]>([]);
  const fileRef = useRef<HTMLInputElement>(null);

  useEffect(() => store.adapter.onStatus?.(setSyncStatus), [store]);
  useEffect(() => {
    const up = () => setOnline(true), down = () => setOnline(false);
    window.addEventListener('online', up); window.addEventListener('offline', down);
    return () => { window.removeEventListener('online', up); window.removeEventListener('offline', down); };
  }, []);
  useEffect(() => { try { localStorage.setItem('sonar.quality', quality); } catch { /* yok say */ } }, [quality]);
  // Seçili/odaklı kayıt silinirse temizle.
  useEffect(() => {
    if (selection) {
      const ok = selection.kind === 'department'
        ? data.departments.some((d) => d.id === selection.id) : data.rooms.some((r) => r.id === selection.id);
      if (!ok) setSelection(null);
    }
    if (focusFloorId && !data.floors.some((f) => f.id === focusFloorId)) setFocusFloorId(null);
  }, [data, selection, focusFloorId]);

  const layouts = useMemo(() => layoutBuilding(data), [data]);
  const warnings = useMemo(() => {
    const name = (id: string) => data.departments.find((d) => d.id === id)?.name ?? data.rooms.find((r) => r.id === id)?.name ?? id;
    const out: string[] = [];
    for (const l of layouts) {
      const floor = data.floors.find((f) => f.id === l.floorId)!;
      if (l.overflow.length) out.push(`${floor.name} — ${t('warn.overflow', { names: l.overflow.map(name).join(', ') })}`);
      if (l.oversize.length) out.push(`${floor.name} — ${t('warn.oversize', { names: l.oversize.map(name).join(', ') })}`);
    }
    return out;
  }, [layouts, data]);

  const select = (s: Selection | null) => { setSelection(s); if (s) setPanel('details'); };

  const exportJson = () => {
    const blob = new Blob([JSON.stringify(data, null, 2)], { type: 'application/json' });
    const a = document.createElement('a');
    a.href = URL.createObjectURL(blob); a.download = 'sonar-veri.json'; a.click();
    URL.revokeObjectURL(a.href);
  };
  const importJson = async (file: File | undefined) => {
    if (!file) return;
    try { setImportErrors(store.replaceAll(JSON.parse(await file.text()))); }
    catch { setImportErrors([t('err.import_invalid')]); }
    if (fileRef.current) fileRef.current.value = '';
  };

  const syncNote = store.adapter.label === 'local' ? t('sync.local')
    : !online ? t('sync.offline')
    : syncStatus === 'error' ? t('sync.cloud_error')
    : syncStatus === 'pending' ? t('sync.cloud_pending') : t('sync.cloud');
  const pendingCount = data.approvals.filter((a) => a.status === 'pending').length;
  const floorsSorted = [...data.floors].sort((a, b) => b.order - a.order);

  return (
    <div className="app">
      <header className="top">
        <div className="brand"><strong>{t('app.title')}</strong><span>{t('app.subtitle')}</span></div>
        <div className="row">
          <label className="inline">{t('quality.label')}
            <select value={quality} onChange={(e) => setQuality(e.target.value as Quality)}>
              <option value="high">{t('quality.high')}</option><option value="low">{t('quality.low')}</option>
            </select>
          </label>
          <button onClick={() => setResetSignal((n) => n + 1)}>{t('btn.reset_view')}</button>
          <button onClick={exportJson}>{t('btn.export')}</button>
          <button onClick={() => fileRef.current?.click()}>{t('btn.import')}</button>
          {onSignOut && <button onClick={onSignOut}>{t('auth.sign_out')}</button>}
          <input ref={fileRef} type="file" accept="application/json" hidden onChange={(e) => void importJson(e.target.files?.[0])} />
        </div>
      </header>

      {importErrors.length > 0 && (
        <div className="banner error" role="alert">
          {t('err.import_invalid')}: {importErrors.slice(0, 3).join(' · ')}
          <button onClick={() => setImportErrors([])}>×</button>
        </div>
      )}
      {warnings.length > 0 && <div className="banner warn">{warnings.join(' | ')}</div>}

      <main className="main">
        <aside className="floors">
          <h2>{t('nav.floors')}</h2>
          <button className={focusFloorId === null ? 'on' : ''} onClick={() => setFocusFloorId(null)}>{t('btn.all_floors')}</button>
          {floorsSorted.map((f) => (
            <button key={f.id} className={focusFloorId === f.id ? 'on' : ''} onClick={() => setFocusFloorId(f.id)}>{f.name}<span className="n">{data.departments.filter((d) => d.floorId === f.id).length + data.rooms.filter((r) => r.floorId === f.id).length}</span></button>
          ))}
        </aside>

        <section className="stage">
          <div className="stats" aria-label="özet">
            <span><b>{data.floors.length}</b> {t('stat.floors')}</span>
            <span><b>{data.departments.length}</b> {t('stat.departments')}</span>
            <span><b>{data.staff.length}</b> {t('stat.staff')}</span>
            <span><b>{data.staff.filter((s) => s.status === 'working').length}</b> {t('status.working')}</span>
            {pendingCount > 0 && <button className="stat-btn" onClick={() => setPanel('approvals')}><b>{pendingCount}</b> {t('stat.pending')}</button>}
          </div>
          <div className="legend" aria-label={t('legend.title')}>
            {(['idle', 'working', 'waiting', 'error'] as const).map((k) => <span key={k}><i className={`dot ${k}`} />{t(`status.${k}`)}</span>)}
            <span>{t('legend.human')}</span><span>{t('legend.ai')}</span>
          </div>
          {ready && (
            <BuildingScene
              data={data} layouts={layouts} selection={selection} focusFloorId={focusFloorId}
              quality={quality} resetSignal={resetSignal} onSelect={select} onFocusFloor={setFocusFloorId}
            />
          )}
          {ready && data.floors.length === 0 && (
            <div className="empty"><h2>{t('building.empty.title')}</h2><p>{t('building.empty.hint')}</p>
              <button className="primary cta" onClick={() => {
                store.upsert('floors', { id: makeId('kat'), name: 'Zemin', order: 0, plateCols: 16, plateRows: 10 });
                setPanel('editor');
              }}>{t('quick.add_floor')}</button></div>
          )}
        </section>

        <aside className="panel">
          <div className="tabs">
            <button className={panel === 'details' ? 'on' : ''} onClick={() => setPanel('details')}>{t('nav.details')}</button>
            <button className={panel === 'editor' ? 'on' : ''} onClick={() => setPanel('editor')}>{t('nav.editor')}</button>
            <button className={panel === 'approvals' ? 'on' : ''} onClick={() => setPanel('approvals')}>
              {t('nav.approvals')}{pendingCount > 0 && <span className="count">{pendingCount}</span>}
            </button>
          </div>
          {panel === 'details' && <Details data={data} store={store} selection={selection} readDoc={readDoc} />}
          {panel === 'editor' && <Editor data={data} store={store} />}
          {panel === 'approvals' && <Approvals data={data} store={store} />}
          <p className={`muted small${syncStatus === 'error' ? ' error' : ''}`} role="status">{syncNote}</p>
        </aside>
      </main>
    </div>
  );
}
