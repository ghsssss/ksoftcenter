#!/bin/sh
# sc base.sh - software-center compatibility base for stock MiWiFi (USB home).
# Replaces upstream /koolshare/scripts/base.sh. All SC state lives under $S.
export KSROOT=/mnt/usb-XXXX/koolshare
export SC_HOME=$KSROOT
export PERP_BASE=$KSROOT/perp
# PATH: keep dirs already prepended by plugins (e.g. $KSROOT/<plugin>/bin) in front, then our
# bin/scripts (so dbus/service/nvram/cru shims win over system tools), then the rest.
case ":$PATH:" in
  *":$KSROOT/bin:"*) ;;
  *)
    _sc_pre=""; _sc_rest=""; _sc_oldifs=$IFS; IFS=:
    for _sc_d in $PATH; do
      [ -n "$_sc_d" ] || continue
      case "$_sc_d" in
        "$KSROOT/bin"|"$KSROOT/scripts") ;;
        "$KSROOT"/*) _sc_pre="${_sc_pre:+$_sc_pre:}$_sc_d" ;;
        *) _sc_rest="${_sc_rest:+$_sc_rest:}$_sc_d" ;;
      esac
    done
    IFS=$_sc_oldifs
    PATH="${_sc_pre:+$_sc_pre:}$KSROOT/bin:$KSROOT/scripts${_sc_rest:+:$_sc_rest}"
    unset _sc_pre _sc_rest _sc_d _sc_oldifs
    ;;
esac
export PATH
export LANIP=127.0.0.1
ACTION=$1
ID=$1

echo_date() {
  echo "【$(TZ=UTC-8 date '+%Y年%m月%d日 %X')】: $*"
}

# Gateway (sc_api) sets SC_RESP_FILE; http_response writes the reply there so the
# API can answer immediately even if the script keeps working (install/remove).
http_response() {
  if [ -n "$SC_RESP_FILE" ]; then
    printf '%s' "$1" > "$SC_RESP_FILE.tmp.$$" 2>/dev/null && mv -f "$SC_RESP_FILE.tmp.$$" "$SC_RESP_FILE" 2>/dev/null
  else
    printf '%s' "$1"
  fi
}

_log() { logger -t sc "$1"; }

# synthetic nvram / dbus / cru / service helpers are binaries in $KSROOT/bin (PATH above);
# fall back to functions if they are missing.
if [ ! -x "$KSROOT/bin/nvram" ]; then
  nvram() { return 0; }
fi
