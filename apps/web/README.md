# SONAR Web (React + TypeScript + Three.js)

```
cd apps/web
npm install
npm run dev      # http://localhost:5173
npm test         # yerleşim vektörleri, depo kuralları, l10n
npm run build
```
- Veri varsayılan olarak tarayıcıda (localStorage), `src/core/sync.ts` içindeki `SyncAdapter` arkasında.
- **Bulut senkron (isteğe bağlı):** `.env.example` dosyasını `.env.local` olarak kopyalayıp Firebase değerlerini doldur; uygulama giriş ister ve Firestore kullanır (`sonar_companies/{cid}/...`). Şirket kimliği sonar-finance `companies/{cid}` ile aynı olmalı. Kural taslağı: `firebase/sonar.rules.fragment`. Bulut ilk açılışta boşsa yerel veri bir kez yüklenir. **Gerçek Firestore'a karşı denenmedi** (docs/03, PROGRESS).
- Yerleşim kuralı `shared/reference/layout.mjs` ile aynıdır; `src/core/layout.test.ts` resmi vektörlerle doğrular.
- Metinler `shared/l10n/tr.json`, renkler `shared/design-tokens.json`'dan gelir.
