#!/bin/sh
# sc_boot.sh - start the adapted KoolShare software center (USB home).
# Idempotent; called from /data/sc_boot.sh (firewall include sc_boot) after USB is mounted.
S=/mnt/usb-XXXX/koolshare
[ -d "$S" ] || exit 0
export PATH=$S/bin:/usr/sbin:/usr/bin:/sbin:/bin
mkdir -p /tmp/sc /tmp/sc/resp /tmp/upload /tmp/var "$S/logs" "$S/conf/dbus" "$S/www" "$S/res" "$S/webs" "$S/init.d" "$S/configs" "$S/jffs/scripts" "$S/jffs/configs/dnsmasq.d" 2>/dev/null
ln -sfn ../res "$S/www/res" 2>/dev/null

# MiWiFi admin integration: overlay the read-only stock LuCI view/controller
# directories with copies on USB that add the "软件中心" menu, the
# /web/softcenter + /web/softcenter/offline routes and their embedded iframe view.
# Re-applied on every boot; umount the two target dirs restores stock UI.
XQ_VIEW_WEB=/usr/lib/lua/luci/view/web
XQ_CTRL_WEB=/usr/lib/lua/luci/controller/web
XQ_OLD_HEADER="$XQ_VIEW_WEB/inc/header.htm"
grep -q " $XQ_OLD_HEADER " /proc/mounts 2>/dev/null && umount "$XQ_OLD_HEADER" 2>/dev/null

if [ -f "$S/miwifi/header.htm" ] && [ -d "$XQ_VIEW_WEB" ]; then
  if [ ! -d "$S/miwifi/view_web" ]; then
    mkdir -p "$S/miwifi/view_web"
    cp -a "$XQ_VIEW_WEB/." "$S/miwifi/view_web/" 2>/dev/null
  fi
  mkdir -p "$S/miwifi/view_web/inc" 2>/dev/null
  cp -f "$S/miwifi/header.htm" "$S/miwifi/view_web/inc/header.htm" 2>/dev/null
  [ -f "$S/miwifi/softcenter.htm" ] && cp -f "$S/miwifi/softcenter.htm" "$S/miwifi/view_web/softcenter.htm" 2>/dev/null
  if [ -f "$S/miwifi/view_web/inc/header.htm" ]; then
    grep -q " $XQ_VIEW_WEB " /proc/mounts 2>/dev/null && umount "$XQ_VIEW_WEB" 2>/dev/null
    mount --bind "$S/miwifi/view_web" "$XQ_VIEW_WEB" 2>/dev/null
  fi
fi

if [ -f "$S/miwifi/softcenter.lua" ] && [ -d "$XQ_CTRL_WEB" ]; then
  if [ ! -d "$S/miwifi/controller_web" ]; then
    mkdir -p "$S/miwifi/controller_web"
    cp -a "$XQ_CTRL_WEB/." "$S/miwifi/controller_web/" 2>/dev/null
  fi
  cp -f "$S/miwifi/softcenter.lua" "$S/miwifi/controller_web/softcenter.lua" 2>/dev/null
  if [ -f "$S/miwifi/controller_web/softcenter.lua" ]; then
    grep -q " $XQ_CTRL_WEB " /proc/mounts 2>/dev/null && umount "$XQ_CTRL_WEB" 2>/dev/null
    mount --bind "$S/miwifi/controller_web" "$XQ_CTRL_WEB" 2>/dev/null
  fi
fi
rm -f /tmp/luci-indexcache 2>/dev/null

# default dbus metadata
if [ ! -f "$S/conf/dbus/softcenter_version" ]; then
  v=$(cat "$S/.soft_ver" 2>/dev/null | tr -d ' \r\n')
  [ -n "$v" ] || v="1.9.32"
  printf '%s' "$v" > "$S/conf/dbus/softcenter_version"
fi
"$S/bin/sc-endpoint" boot >/dev/null 2>&1

# restore managed SC cron entries (tag " # sc:<name>") without touching other entries
CRON=/etc/crontabs/root
[ -f "$CRON" ] || : > "$CRON"
changed=0
if [ -f "$S/conf/crontab_sc" ]; then
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    case "$line" in *' # sc:'*) ;; *) continue ;; esac
    grep -Fqx "$line" "$CRON" 2>/dev/null || { echo "$line" >> "$CRON"; changed=1; }
  done < "$S/conf/crontab_sc"
fi
if [ "$changed" = 1 ]; then
  chmod 600 "$CRON" 2>/dev/null
  /etc/init.d/cron restart >/dev/null 2>&1
fi

# (re)render ASP pages for installed plugins + center
lua "$S/scripts/sc_render.lua" all >"$S/logs/render.log" 2>&1

# private web server on 9992
[ -x "$S/sc_web.sh" ] && /bin/sh "$S/sc_web.sh" start
# start enabled plugins registered in $S/init.d (KoolShare convention: S* start, N* stop)
for f in "$S/init.d"/S*; do
  [ -f "$f" ] || continue
  # skip the upstream softcenter helpers (they wait for Merlin's skipd/httpdb daemons)
  case "$f" in *"/S01softok.sh") continue ;; esac
  case "$f" in *.sh|*.lua) ;; *) continue ;; esac
  ( /bin/sh "$f" start >>"$S/logs/init_boot.log" 2>&1 & )
done
# warm the official catalog cache and prefetch plugin icons (non-blocking, page timeout is 3.5s)
( curl -fsS -m 8 -o /dev/null "http://__SC_LAN_IP__:9992/cgi-bin/sc_repo/softcenter/app.json.js" >/dev/null 2>&1 & )
( [ -x "$S/scripts/sc_icons.sh" ] && /bin/sh "$S/scripts/sc_icons.sh" >/dev/null 2>&1 & )
echo "[sc_boot] $(date '+%Y-%m-%d %H:%M:%S') started http://__SC_LAN_IP__:9992/"
exit 0
