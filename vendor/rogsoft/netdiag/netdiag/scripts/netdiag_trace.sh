#!/bin/sh
# netdiag_trace.sh - MTR / traceroute / ping-TTL fallback route trace
export KSROOT=/koolshare
. /koolshare/scripts/base.sh

UP=/tmp/upload
SUBMIT_LOG="$UP/netdiag_trace_log.txt"
OUT="$UP/netdiag_trace.txt"
mkdir -p "$UP"

dbget() { dbus get "$1" 2>/dev/null | tr -d '\r'; }
echo_date() { echo "【$(TZ=UTC-8 date '+%Y年%m月%d日 %X')】: $*"; }

TRACE_TARGET="$(dbget netdiag_trace_target)"
[ -n "$TRACE_TARGET" ] || TRACE_TARGET="223.5.5.5"
TRACE_COUNT="$(dbget netdiag_trace_count)"
case "$TRACE_COUNT" in ''|*[!0-9]*) TRACE_COUNT=10 ;; esac
[ "$TRACE_COUNT" -ge 1 ] 2>/dev/null || TRACE_COUNT=10
[ "$TRACE_COUNT" -le 30 ] 2>/dev/null || TRACE_COUNT=30

do_trace() {
	echo_date "开始路由追踪：${TRACE_TARGET}（${TRACE_COUNT} 次探测）..."
	if command -v mtr >/dev/null 2>&1; then
		echo_date "使用 mtr 进行追踪。"
		mtr -r -w -c "$TRACE_COUNT" -n "$TRACE_TARGET" 2>&1
	elif command -v traceroute >/dev/null 2>&1; then
		echo_date "使用 traceroute 进行追踪。"
		traceroute -n -m 20 -q 2 -w 2 "$TRACE_TARGET" 2>&1
	else
		echo_date "未找到 mtr/traceroute，使用 ping TTL 逐跳降级追踪。"
		local ttl out ip rtt line
		ttl=1
		while [ "$ttl" -le 20 ]; do
			out="$(ping -n -t "$ttl" -c 2 -W 2 "$TRACE_TARGET" 2>&1)"
			ip="$(printf '%s\n' "$out" | sed -n 's/^From \([0-9.]*\).*/\1/p' | head -n 1)"
			if [ -z "$ip" ]; then
				ip="$(printf '%s\n' "$out" | sed -n 's/.*From \([0-9.]*\):.*/\1/p' | head -n 1)"
			fi
			rtt="$(printf '%s\n' "$out" | sed -n 's/.*time[=<]\([0-9.]*\) ms.*/\1/p' | head -n 1)"
			if printf '%s\n' "$out" | grep -q 'time[=<]'; then
				line="${ttl}  ${ip:-$TRACE_TARGET}  ${rtt:-?} ms  [到达目标]"
			else
				line="${ttl}  ${ip:-*}  [无响应]"
			fi
			echo "$line"
			[ "$ip" = "$TRACE_TARGET" ] && break
			ttl=$((ttl + 1))
		done
	fi
	echo_date "追踪完成。"
}

case "$2" in
	1)
		(
			do_trace
			echo "TRACE_RESULT=OK"
			echo "XU6J03M16"
		) >"$OUT" 2>&1 &
		http_response "$1"
		;;
esac

# 状态脚本入口：返回已有追踪结果给前端
case "$ACTION" in
	status)
		if [ -s "$OUT" ]; then
			http_response "ok"
		else
			http_response "empty"
		fi
		;;
esac
