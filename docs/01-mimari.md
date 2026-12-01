# 01 — Mimari (v0.2.0)

## Bina konsepti: Dikey Modüler Kule (karar: tasarım Claude'a bırakıldı)
Kule siluetinin prestiji + kampüsün modüler yerleşimi. Kat sayısı veriye göre büyür; her kat plakası bloklara (departman/oda) bölünür. Bina boş başlar; kat, departman, oda, personel arayüzden eklenir.

## Temel ilke: yapı veridir
Kat, departman, oda, personel, uygulama bağlantısı = kayıt. Bina bu kayıtlardan çizilir (`docs/02-bina-yerlesim.md`). Koda sabit departman yazılmaz. Veri şeması: `shared/schemas/sonar.schema.json`.

## Katmanlar
1. **Veri + sözleşme** (`shared/`): şema, yerleşim kuralı, test vektörleri, token, l10n. Yalnız Ajan 1 değiştirir.
2. **Web** (`apps/web`): React + Three.js. Düzenleyici + 3D bina + ayrıntı paneli.
3. **Mobil** (`apps/mobile`): Flutter. Hafif bina/kat görünümü, bildirim, onay bekleyenler, düzenleme.
4. **Senkron**: her iki uygulama `SyncAdapter` arayüzüyle konuşur. Şimdi yalnız yerel adaptör vardır.
5. **Uygulama bağlantıları**: bir departmana uygulama bağlanır (`appLinks`).

## Uygulama bağlama seviyeleri (sonar-finance, SONAR Mühendislik...)
| Seviye | Ne yapar | Durum |
|---|---|---|
| `launch` | Departmana tıklayınca uygulama açılır | **Çalışıyor** (web) |
| `summary` | Uygulamanın salt okunur özeti SONAR'da gösterilir | Yok, sözleşmesi yazılacak |
| `action` | SONAR'dan işlem tetiklenir; finansal/kritik işlem onaydan geçer | Yok |
Her uygulamanın kendi veritabanı ve güvenlik sınırı ayrı kalır.
sonar-finance için `summary` seviyesinde aday kaynak `stats/summary` (Firestore); `docs/02-firestore-modeli.md` ve güvenlik kuralları okunmadan sözleşme yazılmaz.

## Değişmez kurallar
1. Ürün adı SONAR; WACC arayüzde marka olarak geçmez.
2. Veri tek doğruluk kaynağı; 3D yalnız onu çizer.
3. Silme, bağlı kayıt varken engellenir (veri kaybı yok).
4. Risk taşıyan işlemler (finansal, silme, kritik ayar, dış gönderim, üretim değişikliği) onay kaydı olmadan yürümez (`approvals`).
5. Metin `shared/l10n/tr.json`, renk `shared/design-tokens.json`'dan; kodda sabit yok.
6. WACC bağlantısı en son iş; önce SONAR kendi başına çalışır.

## AÇIK KARARLAR (kullanıcı seçecek)
- **K1 — Senkron altyapısı.** Öneri: Firebase Firestore (Spark), sonar-finance ile aynı: çevrimdışı önbellek, canlı dinleme, ek sunucu yok. Alternatif: kendi API'miz (daha çok iş, WACC'a daha yakın). Seçilene kadar yerel adaptör.
- **K2 — Mobilde 3D.** Öneri: ilk sürümde kat seçici + 2D kat planı (hafif); 3D sonraya.
- **K3 — Kimlik/giriş.** Öneri: tek kurucu hesabı; K1 ile birlikte karara bağlanır.
