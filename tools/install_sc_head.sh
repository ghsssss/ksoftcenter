#!/bin/sh
# install_sc.sh - 一键部署适配小米原厂固件的 KoolShare 软件中心（含小米后台集成）
# 用法：上传到路由器后执行  sh /tmp/install_sc.sh
# 可选：SC_USB=/mnt/usb-xxxx sh /tmp/install_sc.sh
# 说明：只覆盖软件中心核心文件，保留 USB 上已安装的插件与配置
#       （configs/、conf/dbus、www/repo-icons 等）。

MARKER="__SC_PAYLOAD_BELOW__"

log() { echo "[install_sc] $*"; }
die() { echo "[install_sc] 错误：$*" >&2; exit 1; }

[ "$(id -u)" = "0" ] || die "请用 root 运行（SSH 登录路由器后执行）"

USB="${SC_USB:-}"
if [ -z "$USB" ]; then
  for m in $(df -k 2>/dev/null | awk '$6 ~ /^\/mnt\/usb-/ {print $6}'); do
    if [ -d "$m/koolshare" ]; then
      USB="$m"
      break
    fi
  done
fi
if [ -z "$USB" ]; then
  USB=$(df -k 2>/dev/null | awk '$6 ~ /^\/mnt\/usb-/ {print $4, $6}' | sort -rn | awk 'NR==1 {print $2}')
fi
[ -n "$USB" ] || die "没有找到已挂载的 USB 分区（/mnt/usb-*）"
[ -d "$USB" ] || die "USB 目录不存在：$USB"
touch "$USB/.sc_install_write_test" 2>/dev/null || die "USB 目录不可写：$USB"
rm -f "$USB/.sc_install_write_test"

LAN_IP=$(uci -q get network.lan.ipaddr 2>/dev/null | tr -d '\r\n')
if [ -z "$LAN_IP" ]; then
  LAN_IP=$(ip -4 addr show br-lan 2>/dev/null | awk '/inet / {sub(/\/.*/, "", $2); print $2; exit}')
fi
[ -n "$LAN_IP" ] || LAN_IP=127.0.0.1

S="$USB/koolshare"
log "USB 挂载点：$USB"
log "软件中心目录：$S"
log "路由器 LAN IP：$LAN_IP"

# 1. 解出自包含的 tar.gz
TMP_TAR="/tmp/sc_koolshare_install.tar.gz"
LINE=$(awk -v m="$MARKER" '$0 == m { print NR; exit }' "$0" 2>/dev/null)
[ -n "$LINE" ] || die "脚本缺少内嵌安装包标记（请用 sh install_sc.sh 运行，不要用管道）"
log "解出内嵌安装包..."
tail -n +$((LINE + 1)) "$0" | base64 -d > "$TMP_TAR" || die "base64 解码失败"
tar -tzf "$TMP_TAR" >/dev/null 2>&1 || die "安装包校验失败"

# 2. 备份现有核心文件（不备份插件与配置）
if [ -d "$S" ]; then
  BACKUP="/tmp/sc_install_backup_$(date +%Y%m%d%H%M%S).tar.gz"
  ( cd "$USB" && tar -czf "$BACKUP" \
      koolshare/sc_boot.sh koolshare/sc_web.sh koolshare/scripts koolshare/res \
      koolshare/miwifi koolshare/www/cgi-bin koolshare/webs 2>/dev/null ) || true
  [ -f "$BACKUP" ] && log "已备份旧核心文件：$BACKUP"
  [ -f /data/sc_boot.sh ] && cp -f /data/sc_boot.sh /tmp/sc_boot.sh.bak 2>/dev/null
fi

# 3. 解压覆盖核心文件（保留 configs/、conf/、www/repo-icons 等）
log "解压软件中心核心文件..."
tar -xzf "$TMP_TAR" -C "$USB" || die "解压失败"
rm -f "$TMP_TAR"

# 4. 把模板里的占位符替换成本机实际路径与 LAN IP
log "写入本机 USB 路径与 LAN IP..."
grep -rlE "/mnt/usb-XXXX|__SC_LAN_IP__" "$S" 2>/dev/null | while IFS= read -r f; do
  case "$f" in
    *.png|*.gif|*.ico|*.jpg|*.gz|*.tar) continue ;;
  esac
  head -c 4 "$f" 2>/dev/null | grep -q "ELF" && continue
  sed -i -e "s#/mnt/usb-XXXX#$USB#g" -e "s#__SC_LAN_IP__#$LAN_IP#g" "$f" 2>/dev/null
done

# 5. 权限
chmod 755 "$S/sc_boot.sh" "$S/sc_web.sh" 2>/dev/null
chmod 755 "$S/scripts/"*.sh "$S/scripts/sc_render.lua" 2>/dev/null
chmod 755 "$S/www/cgi-bin/"* 2>/dev/null
chmod 755 "$S/bin/"* 2>/dev/null
[ -e "$S/www/res" ] || ln -sfn ../res "$S/www/res" 2>/dev/null

# 6. 安装开机钩子 /data/sc_boot.sh
log "写入开机钩子 /data/sc_boot.sh..."
cat > /data/sc_boot.sh <<EOF
#!/bin/sh
# SC boot hook - registered as a firewall include (firewall.sc_boot).
# Non-blocking: waits for the USB disk in the background, then boots the adapted software center.
S="$S"
(
  echo "[sc_boot] \$(date '+%Y-%m-%d %H:%M:%S') firewall include hook" >> /tmp/sc_boot.log
  i=0
  while [ ! -x "\$S/sc_boot.sh" ] && [ "\$i" -lt 150 ]; do sleep 1; i=\$((i+1)); done
  if [ ! -x "\$S/sc_boot.sh" ]; then
    echo "[sc_boot] \$S not available, giving up" >> /tmp/sc_boot.log
    exit 0
  fi
  /bin/sh "\$S/sc_boot.sh" >> /tmp/sc_boot.log 2>&1
) >/dev/null 2>&1 &
exit 0
EOF
chmod 755 /data/sc_boot.sh || die "无法写入 /data/sc_boot.sh"

# 7. 注册 firewall.sc_boot（幂等）
FW_CHANGED=0
if uci -q get firewall.sc_boot >/dev/null 2>&1; then
  [ "$(uci -q get firewall.sc_boot.type 2>/dev/null)" = "script" ] || { uci set firewall.sc_boot.type=script; FW_CHANGED=1; }
  [ "$(uci -q get firewall.sc_boot.path 2>/dev/null)" = "/data/sc_boot.sh" ] || { uci set firewall.sc_boot.path=/data/sc_boot.sh; FW_CHANGED=1; }
  [ "$(uci -q get firewall.sc_boot.enabled 2>/dev/null)" = "1" ] || { uci set firewall.sc_boot.enabled=1; FW_CHANGED=1; }
else
  uci set firewall.sc_boot=include
  uci set firewall.sc_boot.type=script
  uci set firewall.sc_boot.path=/data/sc_boot.sh
  uci set firewall.sc_boot.enabled=1
  FW_CHANGED=1
fi
if [ "$FW_CHANGED" = "1" ]; then
  uci commit firewall || die "写入 /etc/config/firewall 失败"
  log "已注册 firewall.sc_boot 开机钩子"
else
  log "firewall.sc_boot 开机钩子已存在"
fi

# 8. 启动 / 重载
log "运行 sc_boot.sh（渲染页面、挂载小米后台集成、启动 9992）..."
if ! /bin/sh "$S/sc_boot.sh" >/tmp/sc_install_boot.log 2>&1; then
  tail -n 30 /tmp/sc_install_boot.log
  die "sc_boot.sh 执行失败"
fi
rm -f /tmp/luci-indexcache
log "重启 9992 独立 Web 服务..."
/bin/sh "$S/sc_web.sh" restart >/dev/null 2>&1 || true
sleep 1

# 9. 校验
CODE=$(curl -s -o /dev/null -w '%{http_code}' -m 10 "http://$LAN_IP:9992/Module_Softcenter.html" 2>/dev/null)
log "软件中心页面 HTTP 状态：${CODE:-无响应}"
if [ "$CODE" != "200" ]; then
  tail -n 20 /tmp/sc_install_boot.log
  die "软件中心未返回 200，请检查 /tmp/sc_install_boot.log"
fi
if grep -q " /usr/lib/lua/luci/view/web " /proc/mounts 2>/dev/null; then
  log "小米后台 overlay 已挂载"
else
  log "警告：小米后台 overlay 未挂载，请检查 $S/miwifi 与 LuCI 目录"
fi
log "页面渲染日志：$S/logs/render.log"

log "部署完成"
log "  软件中心：http://$LAN_IP:9992/"
log "  小米后台：http://$LAN_IP/  → 顶部“软件中心”"
exit 0
__SC_PAYLOAD_BELOW__
