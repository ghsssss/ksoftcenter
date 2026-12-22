#!/bin/sh
# uninstall_sc.sh - 一键卸载适配小米原厂固件的 KoolShare 软件中心
# 用法：sh uninstall_sc.sh [--keep-data] [--no-backup]
#   --keep-data  只移除小米后台集成、开机钩子、定时任务和 9992 服务，保留 koolshare 目录及插件
#   --no-backup  完全卸载时不备份 koolshare 目录（默认先备份到 $USB/koolshare_backup_<时间>.tar.gz）
# 可用 SC_USB=/mnt/usb-xxxx 指定 USB 挂载点。

KEEP_DATA=0
NO_BACKUP=0
for a in "$@"; do
  case "$a" in
    --keep-data) KEEP_DATA=1 ;;
    --no-backup) NO_BACKUP=1 ;;
    -h|--help)
      echo "用法：sh uninstall_sc.sh [--keep-data] [--no-backup]"
      echo "  --keep-data  只移除系统集成和 9992 服务，保留 koolshare 目录及插件"
      echo "  --no-backup  完全卸载时不备份 koolshare 目录"
      exit 0
      ;;
    *) echo "未知参数：$a" >&2; exit 2 ;;
  esac
done

log() { echo "[uninstall_sc] $*"; }
warn() { echo "[uninstall_sc] 警告：$*" >&2; }
die() { echo "[uninstall_sc] 错误：$*" >&2; exit 1; }

run_plugin_uninstall() {
  /bin/sh "$1" >>"$PLOG" 2>&1 &
  p=$!
  i=0
  while kill -0 "$p" 2>/dev/null && [ "$i" -lt 60 ]; do
    sleep 1
    i=$((i+1))
  done
  if kill -0 "$p" 2>/dev/null; then
    kill "$p" 2>/dev/null
    sleep 1
    kill -9 "$p" 2>/dev/null
    return 124
  fi
  wait "$p"
}

[ "$(id -u)" = "0" ] || die "请用 root 运行（SSH 登录路由器后执行）"

USB="${SC_USB:-}"
if [ -z "$USB" ]; then
  for m in $(df -k 2>/dev/null | awk '$6 ~ /^\/mnt\/usb-/ {print $6}'); do
    if [ -f "$m/koolshare/sc_boot.sh" ]; then
      USB="$m"
      break
    fi
  done
fi
if [ -z "$USB" ]; then
  for m in $(df -k 2>/dev/null | awk '$6 ~ /^\/mnt\/usb-/ {print $6}'); do
    if [ -d "$m/koolshare" ]; then
      USB="$m"
      break
    fi
  done
fi
S=""
[ -n "$USB" ] && S="$USB/koolshare"
if [ -n "$S" ]; then
  log "USB 挂载点：$USB"
  log "软件中心目录：$S"
else
  warn "未找到 USB 上的 koolshare 目录，只清理系统集成"
fi

LAN_IP=$(uci -q get network.lan.ipaddr 2>/dev/null | tr -d '\r\n')
[ -n "$LAN_IP" ] || LAN_IP=127.0.0.1

# 1. 停止 9992 独立 Web 服务
if [ -n "$S" ] && [ -x "$S/sc_web.sh" ]; then
  /bin/sh "$S/sc_web.sh" stop >/dev/null 2>&1 || true
fi
if [ -f /tmp/sc/web.pid ]; then
  p=$(cat /tmp/sc/web.pid 2>/dev/null)
  if [ -n "$p" ] && [ -d "/proc/$p" ] && grep -q "uhttpd" "/proc/$p/cmdline" 2>/dev/null; then
    kill "$p" 2>/dev/null
    sleep 1
  fi
fi
if [ -n "$S" ]; then
  for d in /proc/[0-9]*; do
    pid=${d#/proc/}
    [ "$pid" = "$$" ] && continue
    c=$(tr '\0' ' ' < "$d/cmdline" 2>/dev/null)
    case "$c" in
      *uhttpd*"$S/www"*) kill "$pid" 2>/dev/null ;;
    esac
  done
fi
log "已停止 9992 独立 Web 服务"

# 2. 完全卸载：先备份整个 koolshare 目录（在插件卸载脚本改动文件之前）
if [ "$KEEP_DATA" != "1" ] && [ -n "$S" ] && [ -d "$S" ]; then
  if [ "$NO_BACKUP" != "1" ]; then
    BACKUP="$USB/koolshare_backup_$(date +%Y%m%d%H%M%S).tar.gz"
    log "备份 $S 到 $BACKUP ..."
    if ( cd "$USB" && tar -czf "$BACKUP" koolshare ) 2>/dev/null && tar -tzf "$BACKUP" >/dev/null 2>&1; then
      log "备份完成：$BACKUP"
    else
      rm -f "$BACKUP" 2>/dev/null
      die "备份失败，已中止卸载（确认不需要备份可用 --no-backup）"
    fi
  else
    log "已指定 --no-backup，跳过备份"
  fi
fi

# 3. 完全卸载：依次执行各插件自带的卸载脚本，清理插件文件、服务与运行态规则
if [ "$KEEP_DATA" != "1" ] && [ -n "$S" ] && [ -d "$S" ]; then
  export PATH="$S/bin:/usr/sbin:/usr/bin:/sbin:/bin"
  PLOG=/tmp/sc_uninstall_plugins.log
  : > "$PLOG"
  for f in "$S/scripts"/uninstall_*.sh; do
    [ -f "$f" ] || continue
    name=$(basename "$f")
    log "执行插件卸载脚本：$name"
    run_plugin_uninstall "$f" || warn "$name 返回非 0 或超时，详见 $PLOG"
  done
fi

# 4. 完全卸载：结束仍引用 koolshare 目录的残留进程
if [ "$KEEP_DATA" != "1" ] && [ -n "$S" ]; then
  for d in /proc/[0-9]*; do
    pid=${d#/proc/}
    [ "$pid" = "$$" ] && continue
    [ "$pid" = "$PPID" ] && continue
    c=$(tr '\0' ' ' < "$d/cmdline" 2>/dev/null)
    case "$c" in
      *"$S/"*) kill "$pid" 2>/dev/null ;;
    esac
  done
  sleep 1
  for d in /proc/[0-9]*; do
    pid=${d#/proc/}
    [ "$pid" = "$$" ] && continue
    [ "$pid" = "$PPID" ] && continue
    c=$(tr '\0' ' ' < "$d/cmdline" 2>/dev/null)
    case "$c" in
      *"$S/"*) kill -9 "$pid" 2>/dev/null ;;
    esac
  done
fi

# 5. 卸载小米后台 LuCI overlay，恢复原厂页面
for d in /usr/lib/lua/luci/view/web/inc/header.htm /usr/lib/lua/luci/view/web /usr/lib/lua/luci/controller/web; do
  if grep -q " $d " /proc/mounts 2>/dev/null; then
    if umount "$d" 2>/dev/null; then
      log "已卸载小米后台 overlay：$d"
    else
      warn "无法卸载 $d（可能仍被占用，请刷新后台后重试或重启路由器）"
    fi
  fi
done
rm -f /tmp/luci-indexcache 2>/dev/null

# 6. 移除 firewall.sc_boot 开机钩子与 /data/sc_boot.sh
if uci -q get firewall.sc_boot >/dev/null 2>&1; then
  uci -q delete firewall.sc_boot
  uci commit firewall || warn "写入 /etc/config/firewall 失败"
  log "已移除 firewall.sc_boot 开机钩子"
fi
if [ -f /data/sc_boot.sh ]; then
  if grep -Eq "SC boot hook|koolshare" /data/sc_boot.sh 2>/dev/null; then
    rm -f /data/sc_boot.sh
    log "已删除 /data/sc_boot.sh"
  else
    warn "保留非本脚本创建的 /data/sc_boot.sh"
  fi
fi

# 7. 清理带 " # sc:" 标记的定时任务
CRON=/etc/crontabs/root
if [ -f "$CRON" ] && grep -q " # sc:" "$CRON" 2>/dev/null; then
  grep -v " # sc:" "$CRON" > "$CRON.tmp" 2>/dev/null
  cat "$CRON.tmp" > "$CRON"
  rm -f "$CRON.tmp"
  chmod 600 "$CRON" 2>/dev/null
  /etc/init.d/cron restart >/dev/null 2>&1
  log "已清理软件中心定时任务"
fi

# 8. 完全卸载：清理本脚本管理的 dnsmasq drop-in 并重启 dnsmasq
if [ "$KEEP_DATA" != "1" ]; then
  DNS_CHANGED=0
  for f in /tmp/dnsmasq.d/zz-*.conf; do
    [ -f "$f" ] || continue
    if head -n 1 "$f" 2>/dev/null | grep -q "managed by sc service shim"; then
      rm -f "$f"
      DNS_CHANGED=1
    fi
  done
  if [ "$DNS_CHANGED" = "1" ]; then
    /etc/init.d/dnsmasq restart >/dev/null 2>&1
    log "已清理软件中心写入的 DNS 转发配置"
  fi
fi

# 9. 完全卸载：删除 koolshare 目录
if [ "$KEEP_DATA" = "1" ]; then
  log "已保留 $S（--keep-data）"
elif [ -n "$S" ] && [ -d "$S" ]; then
  case "$S" in
    */koolshare) ;;
    *) die "拒绝删除异常路径：$S" ;;
  esac
  rm -rf "$S" || die "删除 $S 失败"
  log "已删除 $S"
fi

rm -rf /tmp/sc /tmp/sc_boot.log /tmp/sc_install_boot.log 2>/dev/null
rm -f /tmp/luci-indexcache 2>/dev/null

# 10. 结果检查
if netstat -ltn 2>/dev/null | grep -q ':9992 '; then
  warn "9992 端口仍在监听，请检查残留的 uhttpd 进程"
fi
if grep -Eq ' /usr/lib/lua/luci/(view|controller)/web ' /proc/mounts 2>/dev/null; then
  warn "小米后台 overlay 仍处于挂载状态"
fi
if uci -q get firewall.sc_boot >/dev/null 2>&1; then
  warn "firewall.sc_boot 仍存在"
fi

if [ "$KEEP_DATA" = "1" ]; then
  log "卸载完成（已保留 $S 及插件数据）"
else
  log "卸载完成，原厂小米后台已恢复"
fi
log "刷新 http://$LAN_IP/ 即可看到原厂界面"
exit 0
