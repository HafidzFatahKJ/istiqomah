#!/bin/sh
# Membuat ulang gambar PNG dari contoh layar (butuh Microsoft Edge).
cd "$(dirname "$0")" && node gabung.mjs || exit 1
E="/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"
U="file:///$(cygpath -m "$PWD/index.html" | sed 's/ /%20/g')"
P=$(mktemp -d)
for s in "layar-utama 1192 1010 hariini,rekap,pnl" "layar-lain 1192 950 form,habit,cadangan" "tema-malam 416 1010 malam"; do
  set -- $s
  "$E" --headless --disable-gpu --hide-scrollbars --force-device-scale-factor=2 --user-data-dir="$(cygpath -w "$P")" --window-size=$2,$3 --virtual-time-budget=3000 --screenshot="$(cygpath -w "$PWD/$1.png")" "$U#$4" 2>/dev/null
done
rm -rf "$P"; ls -la *.png
