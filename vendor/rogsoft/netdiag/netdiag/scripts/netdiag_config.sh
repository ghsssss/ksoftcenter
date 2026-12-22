#!/bin/sh
# netdiag_config.sh - start/stop/apply/export for the netdiag plugin
export KSROOT=/koolshare
. /koolshare/scripts/base.sh

S="$KSROOT"
UP=/tmp/upload
PID_FILE=/var/run/netdiag.pid
MONITOR="$S/scripts/netdiag_monitor.sh"
SUBMIT_LOG="$UP/netdiag_submit_log.txt"
mkdir -p "$UP"

dbget() { dbus get "$1" 2>/dev/null | tr -d '\r'; }

echo_date() { echo "【$(TZ=UTC-8 date '+%Y年%m月%d日 %X')】: $*"; }

log() {
	[ "${NETDIAG_SUBMIT}" = "1" ] && echo_date "$@"
}

# 列出所有正在运行的监控进程 PID（按脚本路径匹配，含并发 ping 的子 shell）
monitor_pids() {
	ps w 2>/dev/null | grep -F "$MONITOR" | grep -v grep | awk '$1 ~ /^[0-9]+$/ {print $1}'
}

# 清理重复的独立主循环实例；返回锁定的主 PID（没有则空）。
# 关键：只杀 PPid=1 的独立实例。主循环的 ping 子进程 PPid=主循环，
# 绝不能按进程名扫杀（watchdog 每 5 分钟会命中一轮采样中的 ping 子进程，
# busybox ping 被 SIGKILL 时不输出统计行，会被误判成 100% 丢包写入事件）。
dedupe_monitors() {
	local lockpid p ppid main=""
	lockpid="$(cat /var/run/netdiag.lock/pid 2>/dev/null)"
	if [ -n "$lockpid" ] && ! kill -0 "$lockpid" 2>/dev/null; then
		lockpid=""
	fi
	for p in $(monitor_pids); do
		[ "$p" = "$lockpid" ] && continue
		ppid="$(awk '/^PPid:/{print $2}' /proc/$p/status 2>/dev/null)"
		[ "$ppid" = "1" ] && kill -9 "$p" >/dev/null 2>&1 || true
	done
	if [ -n "$lockpid" ]; then
		main="$lockpid"
	else
		# 无锁的旧实例：取任意一个独立主循环当作保留者
		for p in $(monitor_pids); do
			ppid="$(awk '/^PPid:/{print $2}' /proc/$p/status 2>/dev/null)"
			if [ "$ppid" = "1" ]; then main="$p"; break; fi
		done
	fi
	if [ -n "$main" ]; then
		printf '%s' "$main" >"$PID_FILE"
	fi
	printf '%s' "$main"
}

fun_start() {
	# 先去重：只保留一个已在运行的实例，避免 watchdog 重复拉起
	local keep
	keep="$(dedupe_monitors)"
	if [ -n "$keep" ] && kill -0 "$keep" 2>/dev/null; then
		log "监控进程已在运行（PID：$keep），已清理重复实例。"
		return 0
	fi
	rm -f "$PID_FILE"
	dbset enable 1 2>/dev/null || true
	start-stop-daemon -S -q -b -m -p "$PID_FILE" -x /bin/sh -- "$MONITOR" </dev/null >/dev/null 2>&1
	if [ ! -f "$PID_FILE" ]; then
		/bin/sh "$MONITOR" >/dev/null 2>&1 &
		echo $! >"$PID_FILE" 2>/dev/null || true
	fi
	sleep 1
	keep="$(dedupe_monitors)"
	if [ -n "$keep" ] && kill -0 "$keep" 2>/dev/null; then
		log "监控已启动，PID：$keep。"
		return 0
	fi
	log "监控启动失败，请检查日志 /tmp/netdiag_monitor.log。"
	return 1
}

fun_stop() {
	dbus set netdiag_enable="0" >/dev/null 2>&1
	# 杀掉所有监控进程（含并发 ping 的子 shell），不留残留
	for p in $(monitor_pids); do
		kill -9 "$p" >/dev/null 2>&1 || true
	done
	start-stop-daemon -K -q -p "$PID_FILE" >/dev/null 2>&1 || true
	rm -f "$PID_FILE"
	rm -rf /var/run/netdiag.lock 2>/dev/null || true
	cru d netdiag_watch >/dev/null 2>&1 || true
	rm -f "$S/init.d/N98netdiag.sh" >/dev/null 2>&1 || true
	log "监控已停止。"
	return 0
}

fun_nat_start() {
	if [ "$(dbget netdiag_enable)" = "1" ]; then
		# 必须软链到 config.sh：N98* 的开机分支在那里处理（后台启动+看门狗），
		# 直接指向 monitor.sh 会在前台跑无限循环、阻塞开机。
		N98="$S/init.d/N98netdiag.sh"
		[ "$(readlink "$N98" 2>/dev/null)" = "$S/scripts/netdiag_config.sh" ] || {
			rm -f "$N98" 2>/dev/null || true
			ln -sf "$S/scripts/netdiag_config.sh" "$N98" 2>/dev/null || true
		}
	else
		rm -f "$S/init.d/N98netdiag.sh" >/dev/null 2>&1 || true
	fi
}

fun_crontab() {
	if [ "$(dbget netdiag_enable)" = "1" ]; then
		cru a netdiag_watch "*/5 * * * * /bin/sh $S/scripts/netdiag_config.sh watchdog"
	else
		cru d netdiag_watch >/dev/null 2>&1 || true
	fi
}

dbset() {
	dbus set "netdiag_$1=$2" >/dev/null 2>&1
}

export_report() {
	local out="$UP/netdiag_report.csv"
	local hist="$UP/netdiag_history.json"
	local tmp="$out.tmp.$$"
	{
		echo "时间,目标,主机,丢包率(%),平均延迟(ms),最大延迟(ms),抖动(ms),接收包数,带宽RX(KB/s),带宽TX(KB/s),带宽占用(%)"
		if [ -r "$hist" ]; then
			awk '
			function jstr(s, key,    p, v, e, c) {
				p = "\"" key "\":\""
				if (match(s, p)) {
					v = substr(s, RSTART + length(p))
					e = 1
					while (e <= length(v)) {
						c = substr(v, e, 1)
						if (c == "\\") { e += 2; continue }
						if (c == "\"") break
						e++
					}
					return substr(v, 1, e - 1)
				}
				return ""
			}
			function jnum(s, key,    p, v) {
				p = "\"" key "\":"
				if (match(s, p)) {
					v = substr(s, RSTART + length(p))
					sub(/^[ \t]*/, "", v)
					sub(/[,}].*$/, "", v)
					return v
				}
				return ""
			}
			function unesc(v) { gsub(/\\\\/, "\\", v); gsub(/\\"/, "\"", v); return v }
			function csvq(v) { gsub(/"/, "\"\"", v); return "\"" v "\"" }
			{
				line = $0
				tm = unesc(jstr(line, "time"))
				brx = jnum(line, "rx"); btx = jnum(line, "tx"); bpct = jnum(line, "pct")
				tpart = line
				p = "\"targets\":["
				pi = index(tpart, p)
				if (pi > 0) {
					tpart = substr(tpart, pi + length(p))
					# 限制在 targets 数组内，避免把 bw 对象的 { 误判为目标
					ci = index(tpart, "]")
					if (ci > 0) tpart = substr(tpart, 1, ci - 1)
				} else tpart = ""
				while ((st = index(tpart, "{")) > 0) {
					tpart = substr(tpart, st + 1)
					en = index(tpart, "}")
					if (en == 0) break
					obj = substr(tpart, 1, en - 1)
					tpart = substr(tpart, en + 1)
					nm = unesc(jstr(obj, "n")); ho = unesc(jstr(obj, "h"))
					printf "%s,%s,%s,%s,%s,%s,%s,%s,%s,%s,%s\n", \
						csvq(tm), csvq(nm), csvq(ho), \
						jnum(obj,"l"), jnum(obj,"a"), jnum(obj,"x"), jnum(obj,"j"), jnum(obj,"r"), \
						brx, btx, bpct
				}
			}
			' "$hist" 2>/dev/null
		fi
	} >"$tmp" && mv -f "$tmp" "$out"
	echo "报告已导出：netdiag_report.csv"
}

# N98* init.d 开机自启动入口
case "${0##*/}" in
	N98*)
		if [ "$(dbget netdiag_enable)" = "1" ]; then
			fun_start >/dev/null 2>&1
			fun_crontab >/dev/null 2>&1
		fi
		exit 0
		;;
esac

case "$ACTION" in
	start)
		dbus set netdiag_enable="1" >/dev/null 2>&1
		fun_start
		fun_nat_start
		fun_crontab
		;;
	stop)
		fun_stop
		;;
	watchdog)
		if [ "$(dbget netdiag_enable)" = "1" ]; then
			NPIDS="$(monitor_pids)"
			if [ -z "$NPIDS" ]; then
				echo "$(date '+%F %T') watchdog: restart monitor" >>/tmp/netdiag_monitor.log
				fun_start >/dev/null 2>&1
			else
				# 有进程但在跑多份：去重到单个，避免重复 ping 制造假丢包
				dedupe_monitors >/dev/null 2>&1
			fi
		fi
		;;
esac

# Web 提交动作：由 sc_api 传入，字段已写入 dbus
case "$2" in
	1)
		(
			NETDIAG_SUBMIT=1; export NETDIAG_SUBMIT
			echo_date "开始应用网络诊断配置..."
			en="$(dbget netdiag_enable)"
			if [ "$en" = "1" ]; then
				fun_stop
				fun_start
				fun_nat_start
				fun_crontab
			else
				fun_stop
			fi
			echo_date "配置已保存并应用。"
			echo "NETDIAG_RESULT=OK"
			echo "XU6J03M16"
		) >"$SUBMIT_LOG" 2>&1 &
		http_response "$1"
		;;
	2)
		rm -f "$UP/netdiag_history.json" "$UP/netdiag_hist.ndjson" "$UP/netdiag_events.json" >/dev/null 2>&1 || true
		http_response "ok"
		;;
	3)
		export_report
		http_response "ok"
		;;
	4)
		# 独立停止动作：与 code 2（清空历史）区分，避免误清空或误停止
		fun_stop
		http_response "ok"
		;;
esac
