# SONAR Masaüstü (Windows)

`apps/web` arayüzünü bir pencerede açan ince Electron kabuğu. Uygulama mantığı webdedir; burada yalnız pencere,
tek örnek kilidi ve güvenli bağlantı yönetimi vardır (dış `http/https` bağlantıları varsayılan tarayıcıda açılır).

## İndirme
GitHub'da **Releases → "SONAR Masaüstü (Windows) - son derleme"** (`desktop-latest`) altındaki `SONAR-<sürüm>-portable.exe`.
Kurulum gerekmez; çift tıklayınca açılır. İmzasız olduğu için Windows "Bilinmeyen yayıncı" uyarısı verebilir:
**Ek bilgi → Yine de çalıştır**.

## Veri
Bulut yapılandırılmamışsa veri bu bilgisayarda (kullanıcı profilinde) yerel saklanır; mobil ile senkron olmaz.
Bulutlu .exe için depo **Settings → Secrets and variables → Actions**'a şunları ekleyip iş akışını yeniden çalıştır:
`VITE_FIREBASE_API_KEY`, `VITE_FIREBASE_AUTH_DOMAIN`, `VITE_FIREBASE_PROJECT_ID`, `VITE_FIREBASE_APP_ID`, `VITE_SONAR_COMPANY_ID`
(değerler `apps/web/.env.example` ile aynı). Bu değerler derlemeye gömülür; indirilen .exe'yi başkalarıyla paylaşma.

## Klavye
F11 tam ekran · F12 geliştirici araçları.

## Derleme
GitHub Actions (`.github/workflows/desktop.yml`) `apps/desktop/**` değişince Windows'ta derler. Elle:
```
cd apps/web && npm ci && npm run build -- --base=./     # göreli yol: file:// için şart
cd ../desktop && npm install && npm run pack            # çıktı: release/SONAR-<sürüm>-portable.exe
```

## Doğrulama durumu
- **Denendi:** Actions'ta derleme başarılı; çıkan .exe içindeki web paketi çıkarılıp Chromium'da `file://` ile açıldı:
  arayüz ve 3D tuval çizildi, konsolda hata yok.
- **Denenmedi:** .exe'nin Windows'ta çalıştırılması (Electron penceresi, F11/F12, tek örnek, dış bağlantı), gerçek GPU'da WebGL,
  SmartScreen davranışı, bulut (Firebase) girişi `file://` kaynağından, otomatik güncelleme (yok).
