# SONAR Dijital Ofis — Proje Özeti

Durum: v0.2 · Aşama: kodlama başladı (web ilk sürüm hazır, mobil sırada)

## 1. Ne yapıyoruz?
SONAR, gerçek bir şirketin dijital ikizi gibi çalışan etkileşimli bir dijital ofistir. Departmanlar, odalar, yöneticiler, AI personel, toplantılar, görevler ve onaylar vardır. 3D bina yalnızca dekor değildir; alttaki görev, ajan, rapor ve onay verisiyle senkron çalışır.

- Kullanıcıya görünen ürün adı: **SONAR**. WACC arayüzde marka olarak görünmez.
- Logo kullanıcı tarafından sonra verilecek; şimdilik geçici metin/işaret.
- Platformlar: mobil uygulama + bilgisayar (masaüstü) uygulaması, birbiriyle senkron.

## 2. Verilen kararlar
1. SONAR ve WACC **ayrı projelerdir**. Sonda ortak bir **sözleşme** (API/servis sınırı) üzerinden birleşecekler.
2. **Sahte veri yok.** Bina boş başlar; kat, departman, oda, personel ve bağlı uygulamaları kullanıcı ekler. WACC bağlantısı en son iş.
3. Kodlama onayı 2026-12-01'de verildi ("başla kodları yazmaya").
4. Bu sohbette Claude Code yok: kodu Claude üretir, kullanıcı depoya ekler.
5. Tek bir tasarım, kullanıcı seçmeden kesinleşmez; küçük adımlarla ilerlenir.
6. Her bölüm sonunda karar beklenir.

## 3. Görsel dil
Premium, gerçekçi, kurumsal teknoloji şirketi. Siyah, antrasit, beyaz, kontrollü yeşil vurgu. Cam cephe, metal, doğal taş, ahşap, dengeli aydınlatma. Oyuncak, low-poly, piksel-art, çizgi film estetiği kullanılmaz. PDF'teki konsept referanstır, değişmez tasarım değildir.

## 4. Bina konseptleri (seçim bekliyor)
| Konsept | Artı | Eksi |
|---|---|---|
| 1. Modern Kule | Prestij, güçlü siluet, kat değiştirme net okunur | Dar kat plakası, daha ağır sahne |
| 2. Kurumsal Kampüs | Geniş katlar, en kolay modüler büyüme, en hafif sahne | Marka silueti zayıf |
| 3. İkonik Teknoloji Kulesi | En akılda kalıcı marka görseli | Yuvarlak planda oda yerleşimi ve dinamik ekleme zor, en pahalı |

Karar: tasarım Claude'a bırakıldı → **dikey modüler kule** (1 + 2 melezi), `docs/01-mimari.md`.

## 5. Departmanlar (ilk kurulum önerisi, sabit liste değil)
Finans, Muhasebe, Mühendislik, CALC, Fatura, Teklif Yönetimi, Satın Alma, Depo ve Stok, İnsan Kaynakları, Hukuk ve Sözleşmeler, Pazarlama, Satış ve CRM, Proje Kontrol, Kalite ve Denetim, Teknoloji.
Finans ≠ Muhasebe, CALC ≠ Mühendislik. Departman, kat, oda ve personel arayüzden eklenebilir, değiştirilebilir, kaldırılabilir olmalı (kod değişikliği gerektirmeden).

## 6. AI personel ve işleyiş
- Her departmanda bir yönetici ajan + gerektiğinde uzman ajanlar.
- Ajan: rol, uzmanlık, model, araçlar, yetkiler, sorumluluklar.
- Görev alma, alt görevlere bölme, devretme, ajanlar arası mesajlaşma, toplantıya katılma.
- Profilde durum (boşta / çalışıyor / bekliyor / hata), görev geçmişi, performans, maliyet.
- AI sağlayıcıları (Claude, OpenAI, Gemini…) merkezi sağlayıcı yönetiminden eklenip çıkarılır; model seçimi görev türüne göre.
- Kurucu nihai karar vericidir. Finansal işlem, veri silme, kritik ayar, dış sisteme gönderim, üretim değişikliği **onaya bağlıdır**.

## 7. Ekranlar
Ana ekran (3D bina, canlı özet, bildirimler, günlük rapor) · Departman ekranı · AI personel detayı · Kurucu yönetim paneli · Toplantı odası · Görev detayı · Sağlayıcı/model ayarları · Departman düzenleyici · Bildirim merkezi · Sistem izleme. Web öncelikli (masaüstü tarayıcı), mobil uygulama ayrı; düşük donanım için kalite seçenekleri.

## 8. 3D nesnelerin gerçek işlevi
Masa/personel tıklanınca profil; departman tıklanınca çalışanlar, görevler, rapor, ayar; toplantı odası tıklanınca toplantı oluşturma ve çıktı; kontrol merkezinde canlı görev akışı, kuyruk, sağlık, onaylar. 3D yerleşim ile veri senkron: departman eklenince bina güncellenir.

## 9. Mimari ilke
3D görsellik, görev orkestrasyonu ve AI sağlayıcı bağlantısı birbirinden ayrı; sınırlar API/servis sözleşmesiyle net. Her uygulamanın kendi veri tabanı ve güvenlik sınırı korunur. İşlem geçmişi, hata kayıtları, yeniden deneme, durumlar, yetki ve onay kayıtları kalıcıdır.

## 10. İlk aşamanın çıktıları (A–H)
A. WACC ağaç ve mimari inceleme özeti · B. Üç bina konsepti · C. Kat listesi ve yerleşim · D. İç mekân konseptleri · E. Ekran tasarımları · F. AI hiyerarşisi, görev devri, toplantı işleyişi · G. WACC entegrasyon yaklaşımı · H. Aşamalı yol haritası, test, onay noktaları.

## 11. Açık sorular
K1 senkron altyapısı (öneri Firebase), K2 mobilde 3D, K3 giriş: `docs/01-mimari.md`. WACC'ın hangi uçları açılacağı en son.
