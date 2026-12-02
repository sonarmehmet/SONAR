# SONAR Mobil (Flutter)

Web ile aynı veri sözleşmesini (v0.2.0) kullanır. Bina boş başlar; veriyi kullanıcı girer (sahte veri yok).

## Kapsam (ilk sürüm)
- Kat seçici + 2D kat planı (docs/01 K2); departman/oda ayrıntısı, bağlı uygulamayı açma (`launch`).
- Düzenleyici: kat, departman, oda, personel, uygulama bağlantısı ekle/düzenle/sil. Bağlı kayıt varken silme engellenir.
- Onaylar: yeni talep oluştur, onayla / reddet (kayıt silinmez, durumu ve `decidedAt` yazılır).
- Veri: üst menüden dışa aktar (JSON panoya) / içe aktar (yapıştır, şemaya göre doğrulanır).
- Yerleşim: `shared/reference/layout.mjs`'in Dart portu (`lib/core/layout.dart`).
- Senkron: `SyncAdapter`; yerel adaptör (varsayılan) ve bulut adaptörü (`lib/core/cloud_adapter.dart`, web `cloudAdapter.ts` portu: yalnız farkı yazar, 500'lük toplu yazma, kendi yankısını almaz, yazılamayan yerel değişikliği uzak veriyle ezmez, okunamayan/geçersiz uzak veride yazmaları engeller).
- Giriş: bulut yapılandırılmışsa e-posta/şifre ile Firebase girişi (`lib/screens/cloud_gate.dart`); sağ üstte senkron durumu ve çıkış.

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

## Bulut (Firebase) — isteğe bağlı
Bulut değerleri verilmezse uygulama yerel çalışır. Gizli değerler depoya yazılmaz, derleme sırasında verilir
(değerler web'deki `apps/web/.env.example` ile aynı Firebase projesinden; Android uygulaması için Firebase konsolunda bir Android app kaydı gerekir):
```
flutter run \
  --dart-define=SONAR_FIREBASE_API_KEY=... \
  --dart-define=SONAR_FIREBASE_APP_ID=... \
  --dart-define=SONAR_FIREBASE_PROJECT_ID=... \
  --dart-define=SONAR_FIREBASE_SENDER_ID=... \
  --dart-define=SONAR_COMPANY_ID=sirket      # sonar-finance'teki companies/{cid} ile aynı olmalı
```
Veri yerleşimi ve kurallar web ile aynıdır (`sonar_companies/{cid}/...`, `firebase/sonar.rules.fragment`).
`flutter create` sonrası Android tarafında: `android/app/build.gradle`'da `minSdk` en az 23, ve release için
`android/app/src/main/AndroidManifest.xml`'e `<uses-permission android:name="android.permission.INTERNET"/>`.

## Doğrulama durumu
Bu kod, Flutter/Dart kurulu olmayan bir ortamda yazıldı. **`flutter analyze` ve `flutter test` henüz çalıştırılmadı** ve bulut köprüsü (`lib/core/firebase_backend.dart`) gerçek Firebase'e karşı hiç denenmedi (adaptör mantığı yalnız sahte sunucu testleriyle, o da çalıştırılmadı);
ilk iş bunları çalıştırıp çıkan hataları düzeltmektir. Android platform klasörü (`android/`) henüz üretilmedi.
