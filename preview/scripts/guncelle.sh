#!/bin/zsh
# Puts the newest build in place and opens it: scripts/guncelle.sh
# The fallback now: development builds update themselves from the local dev feed (scripts/dev-publish.sh, docs/v2/updates.md).
# Use this when that does not work: a build without the updater, a copy too old to have it, or Sparkle refusing an update.
# Waits until the running copy has been quit from its menu; it never ends it by itself, because its shells end with it.
set -e
root=${0:A:h:h}
app="$root/build/Zembil.app" next="$root/build/yeni/Zembil.app"
running() { pgrep -qf "^$root/build/Zembil.app/Contents/MacOS/Zembil"; }

[[ -d "$next" ]] || { echo "Yeni sürüm yok: $next" >&2; exit 1; }
codesign --verify --strict --deep "$next"
if running; then
  echo "Zembil açık. Menü çubuğundaki simgesinden “Zembil’den Çık”ı seç; kapanınca yenisi açılacak (2 dakika bekliyorum)."
  for i in {1..240}; do running || break; sleep 0.5; done
  running && { echo "Hâlâ açık; hiçbir şey değişmedi. Kapatınca komutu yeniden çalıştır." >&2; exit 1; }
fi
rm -rf "${app:?}"
mv "$next" "$app"
open "$app"
echo "Zembil güncellendi ve açıldı."
