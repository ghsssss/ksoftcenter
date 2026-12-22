#!/bin/sh
# sc_icons.sh - prefetch plugin icons from the configured KoolShare repository into
# $S/www/repo-icons (served statically by our 9992 uhttpd, so the LAN browser never
# has to reach the official CDN for icons). Missing icons simply 404 and the page
# falls back to /res/icon-default.png. Safe to run at boot / after source changes.
S=/mnt/usb-XXXX/koolshare
OUT="$S/www/repo-icons"
TMP=/tmp/sc/icons.tmp
mkdir -p "$OUT" /tmp/sc 2>/dev/null
BASE=$("$S/bin/sc-endpoint" get 2>/dev/null | tr -d '\r\n')
[ -n "$BASE" ] || exit 0
BASE=${BASE%/}
curl -fsSL --connect-timeout 3 -m 10 -o "$TMP.cat" "$BASE/softcenter/app.json.js" >/dev/null 2>&1 || exit 0
# catalog lines look like: "name": "frpc",
names=$(grep -o '"name"[[:space:]]*:[[:space:]]*"[A-Za-z0-9_-]*"' "$TMP.cat" 2>/dev/null | sed 's/.*"\([A-Za-z0-9_-]*\)"$/\1/' | sort -u)
for n in $names; do
  dst="$OUT/icon-$n.png"
  [ -s "$dst" ] && continue
  if curl -fsSL --connect-timeout 3 -m 8 -o "$TMP.png" "$BASE/softcenter/softcenter/res/icon-$n.png" >/dev/null 2>&1 && [ -s "$TMP.png" ]; then
    mv -f "$TMP.png" "$dst" 2>/dev/null
  fi
done
rm -f "$TMP.cat" "$TMP.png" "$TMP" 2>/dev/null
exit 0
