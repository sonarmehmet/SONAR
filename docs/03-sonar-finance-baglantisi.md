# 03 — sonar-finance bağlantı sözleşmesi (taslak v0.1, Ajan 1)

Amaç: SONAR'da bir departmana (ör. Muhasebe) sonar-finance'i bağlamak. Üç seviye (`docs/01`): `launch` (çalışıyor), `summary` (bu belge), `action` (sonra).

## Okunan gerçekler (sonar-finance depo, 2026-12-01)
- Altyapı: Firebase **Spark**, Cloud Functions yok. Veri `companies/{cid}/...` altında; her belgede `companyId`.
- Giriş: Firebase Auth (e-posta/şifre). Yetki `users/{uid}` profilinden: `companyId, role('admin'|'employee'), permissions, active`.
- Kurallar: `member(cid)` = profili var, `companyId == cid`, `active == true`. `stats/{id}` ve `project_stats/{id}` için `allow read: if member(cid)`. Varsayılan her şey kapalı (`match /{document=**}` → false).
- Özet kaynağı: `companies/{cid}/stats/summary` = `receivableMinor, payableMinor, cashMinor, bankMinor, months{'YYYY-MM': {incomeMinor, expenseMinor, inMinor, outMinor}}, updatedAt`. Para **tam sayı kuruş**, para birimi `companies/{cid}.currency` (varsayılan TRY).
- sonar-finance bu özeti kendi işlemlerinde günceller; SONAR yalnız **okur**.
- Henüz okunmayanlar: `docs/04-islem-akislari.md` (işlem akışları; `action` seviyesi için gerekir), `firestore.indexes.json`.

## Karar K4 — Aynı Firebase projesi mi, ayrı mı?
| | Aynı proje (öneri) | Ayrı proje |
|---|---|---|
| Giriş | Tek hesap, tek `users/{uid}` profili | İki ayrı giriş, ikisinde de profil |
| `summary` okuma | İstemci doğrudan `stats/summary` okur | Projeler arası kimlik doğrulama gerekir; Functions yok → pratik değil |
| Kural dosyası | **Tek** `firestore.rules`; SONAR parçası eklenir (bkz. `firebase/sonar.rules.fragment`) | İki bağımsız dosya |
| Risk | sonar-finance kuralı deploy edilince SONAR parçası silinebilir → parça sonar-finance deposundaki dosyaya da eklenmeli | Yok |
Öneri: aynı proje; SONAR verisi `sonar_companies/{cid}/...` altında, `cid` sonar-finance `companies/{cid}` ile **aynı** olur (üyelik profili ortak). **Kullanıcı onayı bekliyor.**

## `summary` seviyesi sözleşmesi
SONAR, bir `appLink` için `summaryEndpoint` alanında **Firestore belge yolu** tutar (URL değil): `companies/{cid}/stats/summary`. Okuyucu bu belgeyi dinler ve **AppSummary** biçimine çevirir (`shared/schemas/app-summary.schema.json`):
- `appId`, `fetchedAt`, `status` (`ok | stale | error`), `metrics[]` = `{key, labelKey, kind('money'|'count'|'text'), value, unit?}`.
- sonar-finance eşlemesi: `receivable` (Alacak), `payable` (Borç), `cash` (Kasa), `bank` (Banka), `monthIncome`, `monthExpense` (içinde bulunulan ay `months[YYYY-MM]`; yoksa 0). Değerler kuruş (tam sayı); biçimleme istemcide, **float yok**.
- `stale`: `updatedAt` 24 saatten eskiyse. `error`: belge yok / izin yok / okuma hatası. Hata durumunda son bilinen değer silinmez, "güncel değil" etiketiyle gösterilir.
- Yazma yok. SONAR `stats` altına **hiçbir şey yazmaz**.

## `action` seviyesi (kapsam dışı, yalnız ilke)
SONAR'dan fatura/ödeme tetiklenmesi sonar-finance'in `txns` + bakiye-hareket kuralını (`docs/04`, `firestore.rules` `backedUpdate`) aynen sağlamak zorundadır; bu yüzden SONAR işlemi **kendisi yazmaz**: bir `approval` (`kind: 'financial'`) oluşturur, onaydan sonra sonar-finance'in kendi işlem servisi çalıştırılır. Ayrıntı `docs/04` okunduktan sonra.

## Doğrulama durumu
Kurallar ve alanlar yalnız dosya okunarak çıkarıldı; **emülatörde veya gerçek projede denenmedi**. Uygulama aşamasında emülatörle (`firebase/` yapılandırması sonar-finance'te var) üyelik ve `stats` okuma testi yazılmalı.
