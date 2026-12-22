#!/bin/sh
export KSROOT=/koolshare
. "$KSROOT/scripts/base.sh"

# 停止监控后台进程与定时任务
sh /koolshare/scripts/netdiag_config.sh stop </dev/null >/dev/null 2>&1 || true
# 兜底：直接按 PID 文件结束（进程 comm 是 sh，killall netdiag_monitor 匹配不到）
if [ -f /var/run/netdiag.pid ]; then
	kill "$(cat /var/run/netdiag.pid 2>/dev/null)" >/dev/null 2>&1 || true
	rm -f /var/run/netdiag.pid
fi
cru d netdiag_watch >/dev/null 2>&1 || true
rm -f /koolshare/init.d/N98netdiag.sh >/dev/null 2>&1 || true

rm -f \
	/koolshare/res/icon-netdiag.png \
	/koolshare/scripts/netdiag_config.sh \
	/koolshare/scripts/netdiag_status.sh \
	/koolshare/scripts/netdiag_monitor.sh \
	/koolshare/scripts/netdiag_trace.sh \
	/koolshare/scripts/uninstall_netdiag.sh \
	/koolshare/webs/Module_netdiag.asp \
	/var/run/netdiag.pid \
	/tmp/upload/netdiag_status.json \
	/tmp/upload/netdiag_history.json \
	/tmp/upload/netdiag_events.json \
	/tmp/upload/netdiag_trace.txt \
	/tmp/upload/netdiag_submit_log.txt \
	/tmp/upload/netdiag_report.csv \
	/tmp/netdiag_monitor.log

for field in name title description version install md5; do
	dbus remove "softcenter_module_netdiag_${field}" >/dev/null 2>&1 || true
done

sync
