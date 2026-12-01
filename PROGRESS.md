# PROGRESS — Görev Tahtası

Son güncelleme: 2026-12-01 · Sözleşme: v0.2.0 · Aşama: kodlama (kullanıcı onayı: "başla kodları yazmaya")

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
| — | K1 senkron altyapısı, K2 mobil 3D, K3 giriş: **bekliyor** (docs/01) |

## Faz durumu
| Faz | İçerik | Sahip | Durum |
|---|---|---|---|
| F0 | Sözleşme v0.2.0: şema, yerleşim kuralı, vektörler, token, l10n | Ajan 1 | **bitti**; `shared/tools` testleri 8/8 geçti |
| F1 | Web: 3D bina, düzenleyici (kat/departman/oda/personel/uygulama), ayrıntı paneli, içe/dışa aktarma | Ajan 3 (Ajan 1 yazdı) | **bitti**; vitest 17/17, tsc, vite build, tarayıcıda uçtan uca denendi (aşağıya bak) |
| F2 | Mobil Flutter uygulaması | Ajan 2 | başlamadı — prompt: `docs/AJAN_PROMPTLARI.md` |
| F3 | Senkron (bulut adaptörü) | Ajan 3 + 2 | K1 kararı bekliyor |
| F4 | `launch` bağlama çalışıyor; `summary`/`action` sözleşmesi + sonar-finance bağlantısı | Ajan 1 | başlamadı (sonar-finance docs/02, docs/04, rules okunacak) |
| F5 | SONAR Mühendislik uygulaması | — | başlamadı |
| F6 | AI personel hiyerarşisi, görev devri, toplantı, onay merkezi | — | başlamadı |
| F7 | WACC bağlantısı | Ajan 1 | en son |
| F8 | Logo (SM), departmanların birlikte girilmesi | kullanıcı + Ajan 1 | en son |

## Doğrulama notları (dürüst durum)
- Denendi: yerleşim vektörleri, depo kuralları, l10n anahtarları, şema+referans doğrulaması, Chromium'da (yazılım GL) ekleme/odak/seçim/kalıcılık/silme engeli/mobil genişlikte yatay taşma yok, konsol hatası yok.
- **Denenmedi:** gerçek GPU'da performans, Safari/Firefox, dokunmatik cihazda orbit, 40+ katlı büyük veri, mobil uygulama (yok).
- Bilinen sınırlar: `summary`/`action` seviyeleri yalnız etiket; veri şimdilik tarayıcıya özel (senkron yok); personel 3D'de noktayla gösterilmiyor, panelde listeleniyor.

## Talepler
| Tarih | İsteyen | Talep | Durum |
|---|---|---|---|
| — | — | — | — |
