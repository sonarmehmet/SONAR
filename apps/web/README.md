# SONAR Web (React + TypeScript + Three.js)

```
cd apps/web
npm install
npm run dev      # http://localhost:5173
npm test         # yerleşim vektörleri, depo kuralları, l10n
npm run build
```
- Veri şu an tarayıcıda (localStorage), `src/core/sync.ts` içindeki `SyncAdapter` arkasında. Mobil ile gerçek senkron için bulut adaptörü bekliyor (docs/01-mimari.md, açık karar K1).
- Yerleşim kuralı `shared/reference/layout.mjs` ile aynıdır; `src/core/layout.test.ts` resmi vektörlerle doğrular.
- Metinler `shared/l10n/tr.json`, renkler `shared/design-tokens.json`'dan gelir.
