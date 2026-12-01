# Ajan promptları

Ortak: Önce `PROGRESS.md`, `CONTRACTS.md`, `docs/01-mimari.md`, `docs/02-bina-yerlesim.md` oku. Yalnız kendi klasörüne yaz. Sözleşme/shared değişikliği gerekirse PROGRESS "Talepler" tablosuna yaz. Kullanıcı "kodlamaya başlayabilirsin" demeden kod yazma (şu an verildi). Testler vektörlerle; "bitti" demeden çalıştırıp sonucu yaz, denenmeyeni açıkça yaz.

## Ajan 2 — Mobil (`apps/mobile`, Flutter)
Hedef: web ile aynı veri sözleşmesini kullanan mobil uygulama.
1. Dart modelleri: `shared/schemas/sonar.schema.json` ile birebir (alan adları aynı).
2. `layoutFloor/layoutBuilding` Dart portu; `shared/test-vectors/layout.json` ile birim testi (resmi vektörler geçmeli).
3. `SyncAdapter` benzeri soyutlama + yerel adaptör (K1 kararı gelene kadar). Depo kuralları web ile aynı: bağlı kayıt varken silme engellenir (`apps/web/src/core/store.ts` ve testi referans).
4. Ekranlar: bina/kat seçici + 2D kat planı (K2), departman/oda ayrıntısı, düzenleyici (ekle/düzenle/sil), onay bekleyenler listesi.
5. Renk/metin: `shared/design-tokens.json`, `shared/l10n/tr.json` (sync betiği ile assets'e kopyala; kodda sabit yok).
6. CI: `flutter analyze` + `flutter test`.

## Ajan 3 — Web (`apps/web`)
Durum: ilk sürüm yazıldı (bkz. PROGRESS). Sıradaki: 3D iyileştirmeleri (cephe/malzeme, oda tipi görselleri), personel noktaları, `summary` seviyesi için uygulama bağlama sözleşmesi geldikten sonra canlı özet paneli, onay merkezi ekranı, bulut adaptörü (K1).

## Ajan 1 — Sözleşme/koordinasyon (`docs/ shared/ .github/`)
Şema/vektör sahibi; talepleri işler; `summary`/`action` bağlama sözleşmesi (sonar-finance `docs/02`, `docs/04`, `firestore.rules` okunduktan sonra); K1-K3 kararlarını belgeler; çapraz denetim.
