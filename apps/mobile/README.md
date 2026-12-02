# SONAR Mobil (Flutter)

Web ile aynı veri sözleşmesini (v0.2.0) kullanır. Bina boş başlar; veriyi kullanıcı girer (sahte veri yok).

## Kapsam (ilk sürüm)
- Kat seçici + 2D kat planı (docs/01 K2); departman/oda ayrıntısı, bağlı uygulamayı açma (`launch`).
- Düzenleyici: kat, departman, oda, personel, uygulama bağlantısı ekle/düzenle/sil. Bağlı kayıt varken silme engellenir.
- Onaylar: yeni talep oluştur, onayla / reddet (kayıt silinmez, durumu ve `decidedAt` yazılır).
- Veri: üst menüden dışa aktar (JSON panoya) / içe aktar (yapıştır, şemaya göre doğrulanır).
- Yerleşim: `shared/reference/layout.mjs`'in Dart portu (`lib/core/layout.dart`).
- Senkron: `SyncAdapter` + yerel adaptör (K1 kararına kadar). Bulut adaptörü sonra.

## Kurulum
```
cd apps/mobile
flutter create . --platforms=android --project-name sonar_mobile   # android/ ve platform dosyalarını üretir (lib/ ve pubspec.yaml'a dokunmaz)
tool/sync_shared.sh        # shared/ -> assets/ (metin ve renk kodda sabit değil)
flutter pub get
flutter analyze && flutter test
flutter run
```
`shared/l10n/tr.json` veya `shared/design-tokens.json` değişince `tool/sync_shared.sh` tekrar çalıştırılır;
`tool/sync_shared.sh --check` fark varsa hata verir.

## Doğrulama durumu
Bu kod, Flutter/Dart kurulu olmayan bir ortamda yazıldı. **`flutter analyze` ve `flutter test` henüz çalıştırılmadı**;
ilk iş bunları çalıştırıp çıkan hataları düzeltmektir. Android platform klasörü (`android/`) henüz üretilmedi.
