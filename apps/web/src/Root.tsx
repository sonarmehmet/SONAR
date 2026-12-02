import { useEffect, useMemo, useState } from 'react';
import App from './App';
import { readCloudConfig } from './core/cloud';
import { LocalAdapter } from './core/sync';
import { Store } from './core/store';
import { CloudGate } from './ui/CloudGate';

/** Bulut ortam değişkenleri yoksa bugünkü gibi yerel çalışır. */
export default function Root() {
  const cfg = useMemo(() => readCloudConfig(import.meta.env as Record<string, unknown>), []);
  if (cfg) return <CloudGate cfg={cfg} />;
  return <LocalApp />;
}

function LocalApp() {
  const store = useMemo(() => new Store(new LocalAdapter()), []);
  const [ready, setReady] = useState(false);
  useEffect(() => { void store.init().then(() => setReady(true)); }, [store]);
  return ready ? <App store={store} /> : null;
}
