#!/usr/bin/env bash
# shared/ içindeki ortak dosyaları mobil assets klasörüne kopyalar (kodda sabit renk/metin yok).
# Kullanım:  tool/sync_shared.sh          -> kopyalar
#            tool/sync_shared.sh --check  -> fark varsa hata verir (CI)
set -euo pipefail

here="$(cd "$(dirname "$0")/.." && pwd)"
shared="$here/../../shared"
mkdir -p "$here/assets/l10n"

pairs=(
  "$shared/l10n/tr.json|$here/assets/l10n/tr.json"
  "$shared/design-tokens.json|$here/assets/design-tokens.json"
)

status=0
for p in "${pairs[@]}"; do
  src="${p%%|*}"
  dst="${p##*|}"
  if [[ "${1:-}" == "--check" ]]; then
    if ! cmp -s "$src" "$dst"; then
      echo "FARKLI: $dst (kaynak: $src). tool/sync_shared.sh çalıştır." >&2
      status=1
    fi
  else
    cp "$src" "$dst"
    echo "kopyalandı: $dst"
  fi
done
exit $status
