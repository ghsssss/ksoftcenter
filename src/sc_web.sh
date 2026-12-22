#!/bin/sh
# sc_web.sh - serve the adapted KoolShare software center on the LAN with a private
# uhttpd instance on the LAN interface port 9992, separate from the stock nginx UI.
PATH=/usr/sbin:/usr/bin:/sbin:/bin
S=/mnt/usb-XXXX/koolshare
WWW="$S/www"
BIND=__SC_LAN_IP__
PORT=9992
PIDF=/tmp/sc/web.pid
LOG=/tmp/sc/web.log
mkdir -p /tmp/sc

running() {
  p=$(cat "$PIDF" 2>/dev/null)
  [ -n "$p" ] && [ -d "/proc/$p" ] && grep -q uhttpd "/proc/$p/cmdline" 2>/dev/null
}

case "$1" in
  start)
    running && exit 0
    [ -d "$WWW" ] || exit 1
    [ -e "$WWW/res" ] || ln -sfn ../res "$WWW/res"
    rm -f "$PIDF"
    (
      trap '' HUP
      exec /usr/sbin/uhttpd -f -p "$BIND:$PORT" -h "$WWW" -x /cgi-bin -I index.html -D \
        -n 16 -N 100 -T 135 -t 30 -k 20
    ) </dev/null >>"$LOG" 2>&1 &
    echo $! > "$PIDF"
    sleep 1
    running
    ;;
  stop)
    if running; then kill "$(cat "$PIDF")" 2>/dev/null; fi
    rm -f "$PIDF"
    exit 0
    ;;
  restart)
    "$0" stop
    sleep 1
    "$0" start
    ;;
  status)
    if running; then
      echo "sc web: running (pid $(cat "$PIDF")) http://$BIND:$PORT/"
    else
      echo "sc web: stopped"
      exit 1
    fi
    ;;
  *)
    echo "usage: sc_web.sh {start|stop|restart|status}"
    exit 1
    ;;
esac
