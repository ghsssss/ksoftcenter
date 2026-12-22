#!/bin/sh
# netdiag_status.sh - refresh status JSON and return a short text status
export KSROOT=/koolshare
. /koolshare/scripts/base.sh

UP=/tmp/upload
PID_FILE=/var/run/netdiag.pid
STATUS="$UP/netdiag_status.json"
mkdir -p "$UP"

pid=""
[ -f "$PID_FILE" ] && pid="$(tr -cd '0-9' < "$PID_FILE" 2>/dev/null)"
running=0
if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
	running=1
else
	pid=""
fi

# 占位状态：监控尚未写出过状态时创建，避免前端 404
if [ ! -s "$STATUS" ]; then
	printf '{"running":%s,"pid":"%s","updated":"-","version":"","latest":{"targets":[],"bw":{"rx":0,"tx":0,"pct":0,"if":"-","warn":0}}}\n' \
		"$running" "$pid" >"$STATUS"
else
	# 关键：即使状态文件已存在，也必须按真实 PID 校正 running/pid。
	# 否则监控被 kill -9 后残留的 running:1 会让前端一直误报"运行中"。
	# 监控每轮写出的 pid 为数字（"pid":123），占位文件为字符串（"pid":"123"），两种情况都要兼容。
	sed -i \
		-e "s/\"running\":[01]/\"running\":${running}/" \
		-e "s/\"pid\":\"*[0-9]*\"*/\"pid\":\"${pid}\"/" \
		"$STATUS" 2>/dev/null || true
fi

modver="$(dbus get softcenter_module_netdiag_version 2>/dev/null)"

if [ "$running" = "1" ]; then
	http_response "网络诊断运行中，PID：${pid}（插件 v${modver}）"
else
	http_response "网络诊断未运行（插件 v${modver}）"
fi
