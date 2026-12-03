# CONTRACTS — Sözleşme Sürümü

**Güncel: v0.2.0** — 2026-12-01

Sözleşme: SONAR uygulamaları (mobil, masaüstü) ile veri/servis katmanı arasındaki, ileride WACC'ın da uyacağı ortak sınırdır. Yalnız **Ajan 1** değiştirir; değişiklik buraya kaydedilir.

## Değişiklik kaydı
| Sürüm | Tarih | Değişiklik | Etkilenen |
|---|---|---|---|
| 0.2.0 | 2026-12-01 | Gerçek şema (`shared/schemas/sonar.schema.json`): floors, departments, rooms, staff, appLinks (launch/summary/action), approvals; yerleşim kuralı + resmi vektörler; sahte veri kaldırıldı (bina boş başlar) | tümü |
| 0.1.0 | 2026-11-30 | İlk taslak: varlık listesi ve değişmez kurallar (şemalar henüz yok) | tümü |

## Varlıklar
Uygulanan (v0.2.0): company, floors, departments, rooms, staff (insan/AI), appLinks, approvals.
Sonraki sürümler: görev/alt görev/devir, toplantı, mesaj, bildirim, rapor, sağlayıcı/model, işlem ve hata kaydı.

## Değişmez kurallar
1. Ürün adı SONAR; WACC arayüzde marka olarak geçmez.
2. Departman, kat, oda, personel veri olarak tutulur; sabit kodlanmaz.
3. 3D yerleşim ile veri senkrondur; tek doğruluk kaynağı veridir.
4. Riskli işlemler (finansal işlem, silme, kritik ayar, dış sisteme gönderim, üretim değişikliği) onay kaydı olmadan yürümez.
5. İşlem, hata, yeniden deneme, durum ve onay kayıtları kalıcıdır.
6. Her uygulamanın veri tabanı ve güvenlik sınırı ayrı kalır; yalnız sözleşme uçlarından konuşulur.
7. Mobil ve masaüstü aynı sözleşmeyi kullanır.
8. Metinler ve renkler ortak dosyalardan (`shared/`) alınır; kodda sabit renk/metin yok.
9. Sahte veri yok; veriyi kullanıcı girer. Senkron `SyncAdapter` arkasındadır (docs/01 K1). WACC bağlantısı en son eklenir.
10b. Özet eşlemesi `shared/test-vectors/summary.json` ile doğrulanır; mobil aynı vektörleri geçmelidir (stale: >24 sa veya updatedAt yok; tam sayı olmayan değer 0).
10. Yerleşim kuralı `shared/reference/layout.mjs` + `shared/test-vectors/layout.json`; mobil ve web bunu birebir uygular.
11. Silme, bağlı kayıt varken engellenir.
