#!/bin/sh
set -e

# rogsoft/koolcenter plugin build script (pure-shell plugin, no binary payload)
MODULE="netdiag"
VERSION="1.0"
TITLE="网络丢包诊断"
DESCRIPTION="多目标丢包/抖动监控、MTR路由追踪、带宽占用排查，定位游戏掉Ping"
HOME_URL="Module_netdiag.asp"
TAGS="网络 诊断 游戏"
AUTHOR="ksoftcenter"
LINK="https://github.com/ghsssss/ksoftcenter"
CHANGELOG="首个版本：多目标并发Ping、高频丢包与抖动统计、MTR路由追踪、带宽占用提示、历史趋势图与事件日志。"

DIR="$(cd "$(dirname "$0")" && pwd)"

PLATFORM="$1"
if [ -z "${PLATFORM}" ]; then
	ME=$(basename "$0")
	PLATFORM=$(echo "${ME}" | awk -F"." '{print $1}' | sed 's/build_//g')
	if [ "${ME}" = "build.sh" ]; then
		echo "build error! please run: sh build_hnd.sh|build_mtk.sh|build_qca.sh|build_ipq32.sh|build_ipq64.sh"
		exit 1
	fi
fi

do_build() {
	rm -rf "${DIR}/${MODULE}.tar.gz"
	rm -rf "${DIR}/build" && mkdir -p "${DIR}/build"

	cp -rf "${DIR}/${MODULE}" "${DIR}/build/"
	echo "${PLATFORM}" >"${DIR}/build/${MODULE}/.valid"
	echo "${VERSION}" >"${DIR}/build/${MODULE}/version"

	( cd "${DIR}/build" && tar -zcf "${MODULE}.tar.gz" "${MODULE}" )
	mv -f "${DIR}/build/${MODULE}.tar.gz" "${DIR}/"
	rm -rf "${DIR}/build"

	md5value=$(md5sum "${DIR}/${MODULE}.tar.gz" | tr " " "\n" | sed -n 1p)

	cat >"${DIR}/version" <<-EOF
	${VERSION}
	${md5value}
	EOF

	DATE=$(date +%Y-%m-%d_%H:%M:%S)
	cat >"${DIR}/config.json.js" <<-EOF
	{
	"version":"${VERSION}",
	"md5":"${md5value}",
	"home_url":"${HOME_URL}",
	"title":"${TITLE}",
	"description":"${DESCRIPTION}",
	"tags":"${TAGS}",
	"author":"${AUTHOR}",
	"link":"${LINK}",
	"changelog":"${CHANGELOG}",
	"build_date":"${DATE}"
	}
	EOF

	echo "built ${DIR}/${MODULE}.tar.gz (${PLATFORM}) md5=${md5value}"
}

do_build
