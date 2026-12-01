# 02 — Bina yerleşim kuralı

Mobil ve web aynı binayı çizer. Kural `shared/reference/layout.mjs` (referans) ve `shared/test-vectors/layout.json` (resmi vektörler) ile sabittir; uygulamalar bunu birebir uygular ve vektörlerle test eder.

- Kat: `order` (0 zemin, + üst, − bodrum), plaka `plateCols × plateRows` hücre.
- Blok = o kattaki departman ve odalar; `order`, eşitse `id` sırasıyla dizilir.
- Soldan sağa, bloklar arası 1 hücre koridor. Sığmazsa alt satıra: satır üstü = önceki satırın üstü + en yüksek blok + 1.
- Plakadan büyük blok → `oversize`; yeni satır da sığmazsa → `overflow`. İkisi de **çizilmez ama silinmez**; arayüz uyarı gösterir.
- Dolu katta küçük blok boş yere oturabilir (vektör 2).
