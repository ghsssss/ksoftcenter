#!/bin/sh
# sc_rewrite.sh <dir> - adapt plugin scripts extracted from a KoolShare package to this system:
#   /jffs/.koolshare -> /mnt/usb-XXXX/koolshare ; /koolshare -> /mnt/.../koolshare
#     (only real paths: URLs such as github.com/koolshare/... must stay intact)
#   /jffs/ -> /mnt/.../koolshare/jffs/ ; "source " -> ". " ; bash shebang -> sh
#   bare "/koolshare/scripts/base.sh" -> ". <S>/scripts/base.sh"
#   /usr/bin/skipd -> <S>/bin/skipd (compatibility stub: KoolShare daemon is not present here)
# NOTE: busybox sed 1.25 rejects some combined multi -e substitutions, so run them separately.
S=/mnt/usb-XXXX/koolshare
DIR="$1"
[ -d "$DIR" ] || exit 0
find "$DIR" -type f \( -name "*.sh" -o -name "*.lua" -o -name "*.conf" -o -name "*.postconf" \) 2>/dev/null | while IFS= read -r f; do
  grep -qE '/koolshare|/jffs|source |^#!.*/bash|/usr/bin/skipd|ps *\| *grep' "$f" 2>/dev/null || continue
  # shell scripts sometimes execute base.sh instead of sourcing it
  sed -i 's#^\([ 	]*\)/koolshare/scripts/base\.sh#\1. /mnt/usb-XXXX/koolshare/scripts/base.sh#' "$f" 2>/dev/null
  sed -i 's#^\([ 	]*\)source #\1. #' "$f" 2>/dev/null
  # ASUS LAN bridge is br0; stock MiWiFi firmware names it br-lan (filebrowser
  # uses `ifconfig br0` to get the LAN IP; on MiWiFi it fails and the bind
  # address ends up empty)
  sed -i 's#ifconfig br0#ifconfig br-lan#g' "$f" 2>/dev/null
  # path rewrites: start of file/token or after a delimiter, never after a URL host character
  sed -i 's#^/jffs/\.koolshare#/mnt/usb-XXXX/koolshare#' "$f" 2>/dev/null
  sed -i 's#\([^A-Za-z0-9_.:/-]\)/jffs/\.koolshare#\1/mnt/usb-XXXX/koolshare#g' "$f" 2>/dev/null
  # parameter expansion defaults such as ${VAR:-/koolshare/...}
  sed -i 's#:-/koolshare#:-/mnt/usb-XXXX/koolshare#g' "$f" 2>/dev/null
  sed -i 's#:-/jffs/#:-/mnt/usb-XXXX/koolshare/jffs/#g' "$f" 2>/dev/null
  sed -i 's#^/koolshare#/mnt/usb-XXXX/koolshare#' "$f" 2>/dev/null
  sed -i 's#\([^A-Za-z0-9_.:/-]\)/koolshare#\1/mnt/usb-XXXX/koolshare#g' "$f" 2>/dev/null
  sed -i 's#^/jffs/#/mnt/usb-XXXX/koolshare/jffs/#' "$f" 2>/dev/null
  sed -i 's#\([^A-Za-z0-9_.:/-]\)/jffs/#\1/mnt/usb-XXXX/koolshare/jffs/#g' "$f" 2>/dev/null
  sed -i 's#/usr/bin/skipd#/mnt/usb-XXXX/koolshare/bin/skipd#g' "$f" 2>/dev/null
  # BusyBox `ps | grep -q "..."` matches the grep process itself; bracket the first
  # character so in-progress checks only see the real pull process.
  sed -i 's#ps | grep -q "DockRoot pull homeassistant/home-assistant"#ps w | grep -q "[D]ockRoot pull homeassistant"#g' "$f" 2>/dev/null
  if head -n 1 "$f" 2>/dev/null | grep -q '^#!.*/bash'; then
    sed -i '1s#^#!.*#\#!/bin/sh#' "$f" 2>/dev/null
  fi
  case "$f" in
    *.sh) chmod 755 "$f" 2>/dev/null ;;
  esac
done
exit 0
