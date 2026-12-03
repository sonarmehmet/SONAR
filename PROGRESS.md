# PROGRESS — Görev Tahtası

Son güncelleme: 2026-12-03 · Sözleşme: v0.2.0 · Aşama: kodlama (kullanıcı onayı: "başla kodları yazmaya")

## Çalışma kuralları
1. Sohbet başında `PROGRESS.md`, `CONTRACTS.md`, `docs/01`, `docs/02` oku.
2. Yalnız kendi klasörüne yaz: Ajan 1 → `docs/ shared/ .github/`; Ajan 2 → `apps/mobile/`; Ajan 3 → `apps/web/`.
3. `shared/`/sözleşme değişikliği → **Talepler** tablosu; Ajan 1 işler.
4. Boşta kalan ajan sahibi `—` olan görevi tabloya yazıp alır.
5. Testler vektörlerle; çalıştırılmayan şey "doğrulandı" yazılmaz.
6. Her oturum sonu bu tabloyu güncelle.

## Kararlar
| Tarih | Karar |
|---|---|
| 2026-11-30 | SONAR ve WACC ayrı; sonda ortak sözleşmeyle birleşir. WACC en son iş |
| 2026-12-01 | **Sahte veri yok**: bina boş başlar, kat/departman/personel kullanıcı tarafından eklenir |
| 2026-12-01 | Bina konsepti: dikey modüler kule (tasarım Claude'a bırakıldı) |
| 2026-12-01 | Web: React + TypeScript + Three.js (varsayım). Mobil: Flutter (varsayım, sonar-finance emsali) |
| 2026-12-01 | Departmanlar en son birlikte eklenecek; logo (SM) en son |
| 2026-12-03 | **JARVIS** entegrasyonu en son iş olarak eklendi (kullanıcı hazır kod buldu: https://github.com/halilozat/jarvis). Şimdi hiçbir şey yapılmaz |
| 2026-12-02 | K1 (Firebase Firestore), K2 (mobilde 2D kat planı), K3 (tek kurucu hesabı) **varsayım olarak uygulanıyor**; kullanıcı itirazı gelirse değişir. K4 (aynı Firebase projesi) önerildi, onay bekliyor (docs/03) |

## Faz durumu
| Faz | İçerik | Sahip | Durum |
|---|---|---|---|
| F0 | Sözleşme v0.2.0: şema, yerleşim kuralı, vektörler, token, l10n | Ajan 1 | **bitti**; `shared/tools` testleri 8/8 geçti |
| F1 | Web: 3D bina, düzenleyici, ayrıntı paneli, içe/dışa aktarma, **onay merkezi** | Ajan 3 (Ajan 1 yazdı) | **bitti**; vitest 46/46, tsc, vite build, tarayıcıda uçtan uca denendi |
| F2 | Mobil Flutter uygulaması | Ajan 2 | **kod yazıldı, DERLENMEDİ/TEST EDİLMEDİ** (ortamda Flutter yok): modeller, doğrulama, yerleşim portu, depo, yerel adaptör, 2D kat planı, düzenleyici, onay ekranı, testler. Sıradaki: `flutter create . --platforms=android` + `flutter analyze` + `flutter test` (bkz. `apps/mobile/README.md`) |
| F3 | Senkron: web bulut adaptörü + giriş (kod hazır, sahte arka uçla testli); gerçek Firebase projesi bağlanınca canlı denenecek; mobil adaptör | Ajan 3 + 2 | web **kod bitti, gerçek Firestore'da denenmedi**; mobil bekliyor |
| F4 | `launch` çalışıyor; `summary` sözleşmesi + kural parçası yazıldı (docs/03, `shared/schemas/app-summary.schema.json`, `firebase/sonar.rules.fragment`); web `summary` okuyucusu yazıldı (`apps/web/src/core/summary.ts`, `ui/SummaryView.tsx`; ortak vektör `shared/test-vectors/summary.json`, l10n `metric.*`/`summary.*`); `action` (docs/04 okunacak) yok | Ajan 1 | web okuyucu **bitti** (gerçek Firestore'da denenmedi), mobil okuyucu Ajan 2'de |
| F5 | SONAR Mühendislik uygulaması | — | başlamadı |
| F6 | AI personel hiyerarşisi, görev devri, toplantı, onay merkezi | — | başlamadı |
| F7 | WACC bağlantısı | Ajan 1 | en son |
| F8 | Logo (SM), departmanların birlikte girilmesi | kullanıcı + Ajan 1 | en son |
| F9 | **JARVIS entegrasyonu** — hazır kod: https://github.com/halilozat/jarvis (kullanıcı buldu, 2026-12-03). Sırası: önce repo içeriği ve **lisansı** incelenir (başkasının hesabında; kopyalanabilir mi?), sonra JARVIS'in SONAR'a nasıl bağlanacağı (sesli asistan / AI personel) karara bağlanır, en son uygulanır. Sözleşme olarak `approvals` (riskli işlemlerde onay) ve `staff` (AI personel) kuralları geçerli | Ajan 1 | en son, **başlamadı** |

## Sahiplenilen işler (çakışma önleme — başlamadan önce buraya bak, başlarken buraya yaz)
| Tarih | Ajan | İş | Dokunulan yerler | Durum |
|---|---|---|---|---|
| 2026-12-02 | Ajan 2 (mobil) | Mobil ilk sürüm: modeller, doğrulama, yerleşim portu, depo, yerel adaptör, 2D plan, düzenleyici, onay listesi | `apps/mobile/**` | **yapıldı**, derlenmedi |
| 2026-12-02 | Ajan 2 (mobil) | Mobil: onay talebi oluşturma, içe/dışa aktarma (JSON, panoya kopyala/yapıştır) | yalnız `apps/mobile/lib/**`, `apps/mobile/test/**` | **yapıldı**, derlenmedi/test edilmedi |
| 2026-12-02 | Ajan 2 (mobil) | Mobil bulut adaptörü (web `cloudAdapter.ts` portu) + giriş ekranı + Firebase köprüsü | yalnız `apps/mobile/**` | **yazıldı**; derlenmedi, testler (sahte sunucu) çalıştırılmadı, gerçek Firebase'e karşı denenmedi. Kurulum: `apps/mobile/README.md` "Bulut" |
| 2026-12-03 | Ajan 1 | `.github/workflows/ci.yml`'e `mobile` işi (Talepler'deki istek); JARVIS görevi (F9) | `.github/**`, `PROGRESS.md` | **yapıldı**; CI işi henüz çalışmadı |
| 2026-12-02 | Ajan 2 (mobil) | Mobil `summary` okuyucusu (docs/03 taslağı: `companies/{cid}/stats/summary` -> AppSummary, kuruş/float yok, stale/error), departman ayrıntısında canlı özet kartı, düzenleyicide `summaryEndpoint` alanı | yalnız `apps/mobile/**` | **devam ediyor** (docs/03 taslak v0.1 ve K4'e dayanır; gerçek projede denenmedi) |
| 2026-12-03 | Ajan 2 (mobil, kullanıcı isteğiyle) | Masaüstü (Windows .exe): `apps/desktop/` (Electron kabuğu, web derlemesini sarar) + `.github/workflows/desktop.yml` (windows-latest'te derler, GitHub Releases `desktop-latest`'e koyar). `apps/web`'e dokunmaz (`--base=./` komut satırından verilir) | `apps/desktop/**`, `.github/workflows/desktop.yml` (yeni dosya), `PROGRESS.md` | **yapıldı**: Actions'ta derlendi, `desktop-latest` sürümünde `SONAR-0.1.0-portable.exe` (~106 MB). Windows'ta çalıştırılmadı, bkz. `apps/desktop/README.md` |
| 2026-12-03 | Ajan 2 (kullanıcı isteğiyle: "tasarım kötü, iç işlevsel değil") | Web arayüz yenileme: `apps/web/src/scene/BuildingScene.tsx` (kat boşluğu, kat etiketi, personel avatarları durum rengiyle, departman tonları), `ui/Details.tsx` (durum değiştirme, hızlı personel ekleme), `App.tsx` + `styles.css` (özet çipleri, gösterge, boş durumda "İlk katı ekle"), `shared/l10n/tr.json` (yalnız yeni `stat.*`, `legend.*`, `quick.*`, `scene.*` anahtarları eklendi, mevcutlar değişmedi), `desktop.yml` tetikleyicisi web/shared'i de izler | `apps/web/src/{App.tsx,styles.css,scene/*,ui/Details.tsx}`, `shared/l10n/tr.json`, `apps/mobile/assets/l10n/tr.json` (kopya) | **devam ediyor**: yazıldı, CI'da derlenip görsel kontrol bekliyor. Veri sözleşmesine dokunmaz |
Kural: Bir iş burada başkasına yazılıysa onu alma; web (`apps/web`), `shared/`, `docs/`, `.github/` dosyalarına mobil ajan **dokunmaz** (talep yazar).

## Doğrulama notları (dürüst durum)
- Denendi: yerleşim vektörleri, depo kuralları, l10n anahtarları, şema+referans doğrulaması, Chromium'da (yazılım GL) ekleme/odak/seçim/kalıcılık/silme engeli/mobil genişlikte yatay taşma yok, konsol hatası yok.
- Bulut: adaptör mantığı sahte Firestore ile 17 testte doğrulandı (ilk yükleme, fark alma, 500'lük parçalama, iki istemci, yankı bastırma, hata sonrası veri kaybı olmaması). Sahte yapılandırmayla giriş ekranı ve hatalı giriş mesajı tarayıcıda denendi.
- **Denenmedi:** gerçek Firestore/Auth (bağlantı, kurallar, çevrimdışı kuyruk), gerçek GPU'da performans, Safari/Firefox, dokunmatik orbit, 40+ katlı büyük veri, mobil uygulama (yazılmadı), `firebase/sonar.rules.fragment` emülatörde.
- **Mobil (F2) denenmedi:** `flutter analyze`/`flutter test` hiç çalışmadı; yazılan testler (yerleşim vektörleri, depo kuralları, doğrulama, assets eşitliği) geçti denemez. Çalıştırılabilenler denendi: `tool/sync_shared.sh --check` tamam, mobil l10n anahtarları ortak anahtarlarla çakışmıyor, kodda kullanılan statik l10n anahtarlarının hepsi tanımlı.
- Bilinen sınırlar: `summary`/`action` seviyeleri yalnız etiket; bulut ayarı yoksa veri tarayıcıya özel (apps/web/.env.example); bulutta şirket belgesindeki ad değişikliği canlı izlenmez; personel 3D'de noktayla gösterilmiyor, panelde listeleniyor.

## Talepler
| Tarih | İsteyen | Talep | Durum |
|---|---|---|---|
| 2026-12-02 | Ajan 2 | `.github/workflows/ci.yml`'e `mobile` işi: `working-directory: apps/mobile`; `subosito/flutter-action@v2` (stable), `tool/sync_shared.sh --check`, `flutter pub get`, `flutter analyze`, `flutter test` | **yapıldı** (2026-12-03). Farklar: `flutter create . --platforms=android` + `rm -f test/widget_test.dart` adımları eklendi; `flutter analyze --no-fatal-infos` (kod hiç derlenmediği için yalnız hata/uyarı kırmızı yapar). İlk koşuda çıkan hataları mobil ajan düzeltir |
