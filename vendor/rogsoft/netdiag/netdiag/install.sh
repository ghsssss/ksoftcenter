#!/bin/sh
. /koolshare/scripts/base.sh
alias echo_date='echo 【$(TZ=UTC-8 date -R +%Y年%m月%d日\ %X)】：'

DIR="$(cd "$(dirname "$0")" && pwd)"
module="${DIR##*/}"

install_now() {
	local TITLE="网络丢包诊断"
	local DESCR="多目标丢包/抖动监控、MTR路由追踪、带宽占用排查，定位游戏掉Ping"
	local PLVER="$(tr -d ' \r\n' < "${DIR}/version" 2>/dev/null)"
	[ -n "${PLVER}" ] || PLVER="1.0"

	local ENABLE="$(dbus get ${module}_enable 2>/dev/null)"

	mkdir -p /koolshare/scripts /koolshare/webs /koolshare/res /tmp/upload /koolshare/init.d

	echo_date "安装插件脚本与页面文件..."
	cp -rf "${DIR}/res/"* /koolshare/res/ && \
	cp -rf "${DIR}/scripts/"* /koolshare/scripts/ && \
	cp -rf "${DIR}/webs/"* /koolshare/webs/ && \
	cp -rf "${DIR}/uninstall.sh" "/koolshare/scripts/uninstall_${module}.sh" || {
		echo_date "错误：复制插件资源文件失败！"
		exit 1
	}

	chmod 0755 /koolshare/scripts/${module}_*.sh "/koolshare/scripts/uninstall_${module}.sh" 2>/dev/null || true
	chmod 0644 "/koolshare/webs/Module_${module}.asp" "/koolshare/res/icon-${module}.png" 2>/dev/null || true

	# 首次安装写入默认配置（不覆盖已有配置）
	if [ -z "$(dbus get ${module}_targets 2>/dev/null)" ]; then
		dbus set ${module}_targets="网关|gateway|1;;公网DNS-阿里|223.5.5.5|1;;公网DNS-腾讯|119.29.29.29|1"
	fi
	[ -n "$(dbus get ${module}_interval 2>/dev/null)" ] || dbus set ${module}_interval="1"
	[ -n "$(dbus get ${module}_count 2>/dev/null)" ] || dbus set ${module}_count="10"
	[ -n "$(dbus get ${module}_ping_interval 2>/dev/null)" ] || dbus set ${module}_ping_interval="0.3"
	[ -n "$(dbus get ${module}_loss_threshold 2>/dev/null)" ] || dbus set ${module}_loss_threshold="5"
	[ -n "$(dbus get ${module}_lat_threshold 2>/dev/null)" ] || dbus set ${module}_lat_threshold="150"
	[ -n "$(dbus get ${module}_jitter_threshold 2>/dev/null)" ] || dbus set ${module}_jitter_threshold="30"
	[ -n "$(dbus get ${module}_bw_warn 2>/dev/null)" ] || dbus set ${module}_bw_warn="80"
	[ -n "$(dbus get ${module}_history_max 2>/dev/null)" ] || dbus set ${module}_history_max="120"
	[ -n "$(dbus get ${module}_trace_target 2>/dev/null)" ] || dbus set ${module}_trace_target="223.5.5.5"
	[ -n "$(dbus get ${module}_trace_count 2>/dev/null)" ] || dbus set ${module}_trace_count="10"

	echo_date "写入软件中心元数据..."
	dbus set ${module}_version="${PLVER}"
	dbus set softcenter_module_${module}_version="${PLVER}"
	dbus set softcenter_module_${module}_install="1"
	dbus set softcenter_module_${module}_name="${module}"
	dbus set softcenter_module_${module}_title="${TITLE}"
	dbus set softcenter_module_${module}_description="${DESCR}"

	if [ "${ENABLE}" = "1" ] && [ -x "/koolshare/scripts/${module}_config.sh" ]; then
		echo_date "安装完毕，重新启用 ${TITLE}（保留原有配置）..."
		sh /koolshare/scripts/${module}_config.sh start </dev/null >/dev/null 2>&1 || true
	fi

	sync
	echo_date "${TITLE} 插件 v${PLVER} 安装完毕！"
}

install_now
rm -rf "/tmp/${module}"* >/dev/null 2>&1
exit 0
