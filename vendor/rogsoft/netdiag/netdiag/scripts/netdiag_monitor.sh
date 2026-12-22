#!/bin/sh
# netdiag_monitor.sh - background monitor: multi-target ping + loss/jitter + bandwidth
export KSROOT=/koolshare
. /koolshare/scripts/base.sh

S="$KSROOT"
UP=/tmp/upload
PID_FILE=/var/run/netdiag.pid
CONF="$UP/.netdiag_targets"
HIST="$UP/netdiag_hist.ndjson"
HIST_JSON="$UP/netdiag_history.json"
STATUS="$UP/netdiag_status.json"
EVENTS="$UP/netdiag_events.json"
BW_PREV="$UP/.netdiag_bw_prev"
LOG=/tmp/netdiag_monitor.log

mkdir -p "$UP" /tmp/sc

# 单实例锁：即使被 watchdog / 开机脚本重复拉起，多余实例也会在此自行退出。
# 注：并发 ping 的子 shell 不会执行这一段（它们只运行函数），因此不受影响。
LOCKDIR=/var/run/netdiag.lock
if ! mkdir "$LOCKDIR" 2>/dev/null; then
	if [ -f "$LOCKDIR/pid" ]; then
		oldpid=$(cat "$LOCKDIR/pid" 2>/dev/null)
		if [ -n "$oldpid" ] && kill -0 "$oldpid" 2>/dev/null; then
			exit 0
		fi
	fi
	rm -rf "$LOCKDIR" 2>/dev/null
	mkdir "$LOCKDIR" 2>/dev/null || exit 0
fi
printf '%s\n' "$$" >"$LOCKDIR/pid" 2>/dev/null
trap 'rm -rf "$LOCKDIR" 2>/dev/null' EXIT INT TERM

dbget() { dbus get "$1" 2>/dev/null | tr -d '\r'; }

jesc() {
	printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr -d '\r\n\t'
}

# 把文本形式的 targets 配置转成运行时配置（每行 名称<TAB>主机<TAB>启用）
# 用户配置以 ;; 分隔目标，每条内部以 | 分隔：名称|主机|启用。
# 从右往左切分，使"名称"本身可以包含 |（只按最后两个 | 定位 host/en）。
# 内部 CONF 改用 TAB 分隔，避免名称里的 | 影响后续读取。
build_conf() {
	local raw idx name host en rest line
	raw="$(dbget netdiag_targets)"
	: >"$CONF"
	idx=0
	printf '%s\n' "$raw" | tr ';' '\n' | while IFS= read -r line; do
		case "$line" in *'|'*) ;; *) continue ;; esac
		en="${line##*|}"
		rest="${line%|*}"
		case "$rest" in *'|'*) host="${rest##*|}"; name="${rest%|*}" ;; *) host="$rest"; name="" ;; esac
		name=$(printf '%s' "$name" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
		host=$(printf '%s' "$host" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | tr -d '\t\r\n')
		en=$(printf '%s' "$en" | tr -d ' \r\n')
		[ -n "$host" ] || continue
		[ "$en" = "0" ] && continue
		idx=$((idx + 1))
		printf '%s\t%s\t%s\n' "$name" "$host" "$idx" >>"$CONF"
	done
}

# 解析特殊主机名 gateway -> 真实网关 IP
resolve_host() {
	local h="$1" gw
	case "$h" in
		gateway|gw|GATEWAY)
			gw="$(nvram get gateway 2>/dev/null)"
			[ -n "$gw" ] || gw="$(nvram get wan_gateway 2>/dev/null)"
			[ -n "$gw" ] || gw="$(route -n 2>/dev/null | awk '$1=="0.0.0.0"{print $2; exit}')"
			[ -n "$gw" ] || gw="192.168.1.1"
			printf '%s' "$gw"
			;;
		*) printf '%s' "$h" ;;
	esac
}

# 探测 busybox ping 支持的选项：PING_I_OK（-i 间隔）、PING_W_OK（-W 超时）
# 精简固件可能缺其中某项，逐项探测后按需拼装参数，避免整批 ping 全部失败。
PING_I_OK=0
PING_W_OK=0
PI_RESULT="0.3"
probe_ping_opts() {
	ping -n -i 1 -c 1 127.0.0.1 >/dev/null 2>&1 && PING_I_OK=1
	ping -n -W 1 -c 1 127.0.0.1 >/dev/null 2>&1 && PING_W_OK=1
	PI_RESULT="$(dbget netdiag_ping_interval)"
	case "$PI_RESULT" in
		''|*[!0-9.]*) PI_RESULT="0.3" ;;
	esac
	# 小数间隔需 -i 支持且实测可用，否则回落到 1 秒整数间隔
	if [ "$PING_I_OK" = "1" ] && ! ping -n -i "$PI_RESULT" -c 1 127.0.0.1 >/dev/null 2>&1; then
		PI_RESULT="1"
	fi
}

# 单目标一批 ping，输出到临时文件
run_ping() {
	local host="$1" out="$2" pi="$3" cnt="$4" args="-n"
	[ "$PING_W_OK" = "1" ] && args="$args -W 2"
	[ "$PING_I_OK" = "1" ] && args="$args -i $pi"
	# shellcheck disable=SC2086
	ping $args -c "$cnt" "$host" >"$out" 2>&1
}

# POSIX sh 不支持浮点比较，交给 awk 处理（固件自带 busybox awk）
ge_num() {
	awk -v a="$1" -v b="$2" 'BEGIN { exit !(a + 0 >= b + 0) }' 2>/dev/null
}

# 从一批 ping 输出中解析：loss avg max jitter received
parse_ping() {
	local f="$1" loss avg max jit recv
	recv=$(grep -c 'time[=<]' "$f" 2>/dev/null)
	[ -n "$recv" ] || recv=0
	loss=$(sed -n 's/.* \([0-9][0-9.]*\)% packet loss.*/\1/p' "$f" 2>/dev/null | tail -n 1)
	case "$loss" in ''|*[!0-9]*)
		# 统计行缺失（ping 被中断/输出不完整）：用实际收包数推算，绝不把有回包的采样误判成 100%
		case "$CNT" in ''|*[!0-9]*) CNT=10 ;; esac
		loss=$(( (CNT - recv) * 100 / CNT ))
		[ "$loss" -ge 0 ] || loss=0
	;; esac
	read avg max jit <<EOF
$(awk '
	match($0, /time[=<][0-9.]+/) {
		s = substr($0, RSTART, RLENGTH); sub(/time[=<]/, "", s); v = s + 0
		if (n == 0) { min = v; max = v; prev = v }
		if (v < min) min = v
		if (v > max) max = v
		sum += v; n++
		if (n > 1) { d = v - prev; if (d < 0) d = -d; js += d }
		prev = v
	}
	END {
		if (n > 0) printf "%.1f %.1f %.1f", sum / n, max, (n > 1 ? js / (n - 1) : 0)
		else printf "0.0 0.0 0.0"
	}
' "$f" 2>/dev/null)
EOF
	[ -n "$avg" ] || avg="0.0"
	[ -n "$max" ] || max="0.0"
	[ -n "$jit" ] || jit="0.0"
	printf '%s %s %s %s %s' "$loss" "$avg" "$max" "$jit" "$recv"
}

#  bandwidth: 输出 "rxKB txKB pct iface warn"
sample_bw() {
	local iface rxb txb now dt rxk txk pct=0 warn=0 speed
	local prev_line prev_t prev_rx prev_tx
	iface="$(nvram get wan_ifname 2>/dev/null)"
	[ -n "$iface" ] || iface="$(nvram get wan0_ifname 2>/dev/null)"
	[ -n "$iface" ] || iface="$(route -n 2>/dev/null | awk '$1=="0.0.0.0"{print $NF; exit}')"
	[ -n "$iface" ] || iface="eth0"
	read rxb txb <<EOF
$(awk -v i="$iface" -F: '
	{ dev=$1; gsub(/^[ \t]+|[ \t]+$/, "", dev) }
	dev == i { sub(/^[ \t]+/, "", $2); split($2, a, /[ \t]+/); print a[1], a[9]; exit }
' /proc/net/dev 2>/dev/null)
EOF
	[ -n "$rxb" ] || rxb=0
	[ -n "$txb" ] || txb=0
	now=$(date +%s)
	prev_line="$(cat "$BW_PREV" 2>/dev/null)"
	prev_t=$(printf '%s' "$prev_line" | awk '{print $1}')
	prev_rx=$(printf '%s' "$prev_line" | awk '{print $2}')
	prev_tx=$(printf '%s' "$prev_line" | awk '{print $3}')
	dt=$((now - prev_t))
	[ "$dt" -gt 0 ] || dt=1
	if [ -n "$prev_t" ] && [ "$prev_rx" != "" ]; then
		rxk=$(( (rxb - prev_rx) / dt / 1024 ))
		txk=$(( (txb - prev_tx) / dt / 1024 ))
		[ "$rxk" -ge 0 ] || rxk=0
		[ "$txk" -ge 0 ] || txk=0
	else
		rxk=0; txk=0
	fi
	printf '%s %s %s\n' "$now" "$rxb" "$txb" >"$BW_PREV"
	speed=$(cat "/sys/class/net/$iface/speed" 2>/dev/null)
	case "$speed" in ''|*[!0-9]*) speed=0 ;; esac
	if [ "$speed" -gt 0 ]; then
		pct=$(( (rxk > txk ? rxk : txk) * 8 * 100 / (speed * 1024) ))
		[ "$pct" -gt 100 ] && pct=100
		bw_warn="$(dbget netdiag_bw_warn)"
		case "$bw_warn" in ''|*[!0-9]*) bw_warn=80 ;; esac
		[ "$pct" -ge "$bw_warn" ] && warn=1
	fi
	printf '%s %s %s %s %s' "$rxk" "$txk" "$pct" "$iface" "$warn"
}

cleanup() {
	[ -n "$PING_PIDS" ] && kill $PING_PIDS >/dev/null 2>&1
	rm -f "$PID_FILE"
	exit 0
}
trap cleanup INT TERM
PING_PIDS=""

echo "$$" >"$PID_FILE"
echo "$(date '+%F %T') netdiag monitor started" >>"$LOG"

probe_ping_opts
PI="$PI_RESULT"
CNT="$(dbget netdiag_count)"
case "$CNT" in ''|*[!0-9]*) CNT=10 ;; esac
[ "$CNT" -ge 1 ] 2>/dev/null || CNT=10
LOSS_TH="$(dbget netdiag_loss_threshold)"
case "$LOSS_TH" in ''|*[!0-9]*) LOSS_TH=5 ;; esac
LAT_TH="$(dbget netdiag_lat_threshold)"
case "$LAT_TH" in ''|*[!0-9]*) LAT_TH=150 ;; esac
JIT_TH="$(dbget netdiag_jitter_threshold)"
case "$JIT_TH" in ''|*[!0-9]*) JIT_TH=30 ;; esac
GAP="$(dbget netdiag_interval)"
case "$GAP" in ''|*[!0-9]*) GAP=0 ;; esac
HMAX="$(dbget netdiag_history_max)"
case "$HMAX" in ''|*[!0-9]*) HMAX=120 ;; esac
[ "$HMAX" -ge 10 ] 2>/dev/null || HMAX=120
[ "$HMAX" -le 2000 ] 2>/dev/null || HMAX=2000

while [ "$(dbget netdiag_enable)" = "1" ]; do
	build_conf
	[ -s "$CONF" ] || { sleep 2; continue; }

	TS=$(date +%s)
	TS_HUMAN=$(date '+%F %T')
	SNAP_TARGETS=""
	PING_PIDS=""
	TMPDIR_ROUND="/tmp/.netdiag_round_$$"
	mkdir -p "$TMPDIR_ROUND"

	idx=0
	while IFS="$(printf '\t')" read -r name host order; do
		[ -n "$host" ] || continue
		idx=$((idx + 1))
		realhost="$(resolve_host "$host")"
		out="$TMPDIR_ROUND/p$idx"
		run_ping "$realhost" "$out" "$PI" "$CNT" &
		PING_PIDS="$PING_PIDS $!"
	done <"$CONF"
	wait

	idx=0
	while IFS="$(printf '\t')" read -r name host order; do
		[ -n "$host" ] || continue
		idx=$((idx + 1))
		out="$TMPDIR_ROUND/p$idx"
		read loss avg max jit recv <<EOF
$(parse_ping "$out")
EOF
		bad=0
		reason=""
		if ge_num "$loss" "$LOSS_TH"; then bad=1; reason="丢包${loss}%"; fi
		avgint=${avg%%.*}
		if [ "$avgint" -ge "$LAT_TH" ] 2>/dev/null; then bad=1; reason="${reason} 延迟${avg}ms"; fi
		jitint=${jit%%.*}
		if [ "$jitint" -ge "$JIT_TH" ] 2>/dev/null; then bad=1; reason="${reason} 抖动${jit}ms"; fi

		[ -z "$SNAP_TARGETS" ] || SNAP_TARGETS="$SNAP_TARGETS,"
		SNAP_TARGETS="$SNAP_TARGETS{\"n\":\"$(jesc "$name")\",\"h\":\"$(jesc "$host")\",\"l\":$loss,\"a\":$avg,\"x\":$max,\"j\":$jit,\"r\":$recv,\"bad\":$bad}"

		if [ "$bad" = "1" ]; then
			printf '{"t":%s,"time":"%s","name":"%s","host":"%s","loss":%s,"avg":%s,"max":%s,"jitter":%s,"reason":"%s"}\n' \
				"$TS" "$TS_HUMAN" "$(jesc "$name")" "$(jesc "$host")" "$loss" "$avg" "$max" "$jit" "$(jesc "$reason")" >>"$EVENTS"
		fi
	done <"$CONF"

	# 事件日志只保留最近 500 条，防止长期运行无限膨胀
	if [ -f "$EVENTS" ] && [ "$(wc -l <"$EVENTS" 2>/dev/null)" -gt 500 ]; then
		tail -n 500 "$EVENTS" >"$EVENTS.tmp.$$" && mv -f "$EVENTS.tmp.$$" "$EVENTS" || true
	fi

	read rxk txk pct iface bw_warn <<EOF
$(sample_bw)
EOF

	SNAP="{\"t\":$TS,\"time\":\"$TS_HUMAN\",\"targets\":[$SNAP_TARGETS],\"bw\":{\"rx\":$rxk,\"tx\":$txk,\"pct\":$pct,\"if\":\"$(jesc "$iface")\",\"warn\":$bw_warn}}"
	printf '%s\n' "$SNAP" >>"$HIST"

	# 原始历史文件同样截断到最近 HMAX 条，防止长期运行无限增长 / tail 越来越慢
	if [ "$(wc -l <"$HIST" 2>/dev/null)" -gt "$HMAX" ]; then
		tail -n "$HMAX" "$HIST" >"$HIST.tmp.$$" && mv -f "$HIST.tmp.$$" "$HIST" || true
	fi

	# 重建历史 JSON（仅最近 HMAX 条）
	{
		printf '['
		awk 'NR>1{printf ","} {printf "%s", $0}' "$HIST"
		printf ']'
	} >"$HIST_JSON.tmp.$$" && mv -f "$HIST_JSON.tmp.$$" "$HIST_JSON"

	# 最新状态
	{
		printf '{"running":1,"pid":%s,"updated":"%s","version":"%s","ping_interval":"%s","count":%s,"history_max":%s,' \
			"$$" "$TS_HUMAN" "$(dbget netdiag_version)" "$PI" "$CNT" "$HMAX"
		printf '"latest":%s}\n' "$SNAP"
	} >"$STATUS.tmp.$$" && mv -f "$STATUS.tmp.$$" "$STATUS"

	rm -rf "$TMPDIR_ROUND"
	[ "$GAP" -gt 0 ] 2>/dev/null && sleep "$GAP"
done

echo "$(date '+%F %T') netdiag monitor stopped" >>"$LOG"
rm -f "$PID_FILE"
