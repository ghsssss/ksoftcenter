# netdiag — 网络丢包诊断

KoolShare 软件中心插件，用于排查「玩英雄联盟突然掉 Ping」这类间歇性网络问题。

## 功能

- **多目标并发监控**：默认监控网关、公网 DNS（223.5.5.5 / 119.29.29.29），可自定义任意 IP/域名（例如游戏服务器）。
- **高频丢包 + 抖动统计**：每秒一次 Ping，统计丢包率、平均/最大延迟、抖动（相邻 RTT 的平均绝对偏差），定位瞬时抖动。
- **MTR 路由追踪**：优先使用 `mtr`，其次 `traceroute`，最后用 `ping -t` 逐跳 TTL 降级实现，定位是哪一跳运营商节点丢包。
- **带宽占用提示**：采集 WAN 口收发速率，当上行/下行占用过高并伴随延迟升高时给出提示（排查 downloading 占满带宽导致的突发高延迟）。
- **历史趋势图 + 事件日志**：Web 页面展示各目标随时间变化的丢包/延迟曲线，记录丢包与抖动事件，支持 CSV 导出。

## 诊断思路

1. 网关丢包 → 问题在局域网 / Wi-Fi / 路由器本身；
2. 网关正常但公网 DNS 丢包 → 问题在光猫 / 运营商接入段；
3. 仅游戏服务器丢包 → 问题在游戏专线 / 服务器侧；
4. MTR 某一跳之后开始丢包 → 定位到具体运营商节点；
5. 丢包伴随带宽占满 → 需要 QoS 或限制下载。

## 构建

```sh
sh build_ipq64.sh     # 生成 netdiag.tar.gz，平台标记 ipq64
```

纯 shell 实现，不依赖任何二进制文件，因此适用于 hnd / qca / ipq32 / ipq64 / mtk 全部平台。

## 部署到路由器（备忘，别再踩坑）

### 路由器环境

- 地址 `192.168.50.1`，SSH `root` / `root`（小米 RM1800，aarch64，busybox ash）。
- 软件中心实际路径在 USB：`/mnt/usb-647a0d61/koolshare`（**不是** `/koolshare`；`/koolshare` 符号链接并不存在）。
- 私有 uhttpd：`uhttpd -f -p 192.168.50.1:9992 -h /mnt/usb`（注意 `-h /mnt/usb`），页面 `http://192.168.50.1:9992/Module_xxx.html`。
- `SFTP 不可用`（EOF during negotiation），传文件用 `cat > file` + stdin，或 base64 分块追加后 `base64 -d`；单条命令过长（>8KB）会把 SSH 连接挤断，必须分块（每块 ≤1200 字符实测可靠）。
- 小米后台外壳页 `http://192.168.50.1/cgi-bin/luci/;stok=xxx/web/softcenter`，内嵌 `iframe` 加载 9992 端口的软中心首页。

### 页面渲染：必须用路由器原生渲染器，不要手工模拟

软中心自带的渲染器 `/mnt/usb-647a0d61/koolshare/scripts/sc_render.lua` 负责：
`/_api/` → `/cgi-bin/sc_api/`、`/_temp/` → `/cgi-bin/sc_temp?f=`、body 加 `id="app" skin="ASUSWRT"`、head 注入 sc-embedded 脚本、内部链接加 `?v=版本戳`、`.asp` 目录写跳转页。

**正确做法**：改完 `webs/Module_netdiag.asp` 后直接在路由器上跑：

```sh
/usr/bin/lua /mnt/usb-647a0d61/koolshare/scripts/sc_render.lua netdiag
# 或全部页面
/usr/bin/lua /mnt/usb-647a0d61/koolshare/scripts/sc_render.lua all
```

**两个坑**：
1. 源码 `src/scripts/sc_render.lua` 里 `local S = "/mnt/usb-XXXX/koolshare"` 是占位符，往路由器覆盖部署后必须 `sed -i 's#/mnt/usb-XXXX/koolshare#/mnt/usb-647a0d61/koolshare#g'`，否则渲染静默失败（rc=0 但没输出）。
2. 页面改版后要升级 `sc_render.lua` 里的版本戳 `V = "20261222h"`（+1 递增），否则浏览器对 `?v=` 不变的链接一直用缓存的旧 HTML。

### 手工部署页面（万不得已时）必须完成的全部变换

```python
s = s.replace('/_api/', '/cgi-bin/sc_api/')
s = s.replace('"/_api"', '"/cgi-bin/sc_api"')
s = s.replace('/_temp/', '/cgi-bin/sc_temp?f=')
s = s.replace('/_upload', '/cgi-bin/sc_upload')
s = re.sub(r'Module_(\w+)\.asp', r'Module_\1.html', s)
s = s.replace('<body>', '<body id="app" skin="ASUSWRT">', 1)   # 注入脚本插到 <head> 之后
```

漏掉 URL 改写的症状：页面永远卡在「正在读取状态…」（所有 `/_api/`、`/_temp/` 请求 404）。
同时要把改好的 `webs/Module_netdiag.asp` 上传到路由器，保证下次原生渲染结果一致。

### Shell 脚本部署

脚本里写死 `/koolshare`，实际部署后必须替换为 USB 路径，否则 `. base.sh` 失败、脚本中断：

```sh
sed -i 's#/koolshare#/mnt/usb-647a0d61/koolshare#g' /mnt/usb-647a0d61/koolshare/scripts/netdiag_*.sh
/bin/sh -n <脚本>   # 语法检查
```

（完整重装走 `install_sc.sh` 时 `sc_rewrite.sh` 会自动做这件事；手动单文件部署必须自己替换。）

### 本地源清单

软中心首页插件列表的数据源是 `/mnt/usb-647a0d61/koolshare/www/local-repo/softcenter/app.json.js`。
新插件必须往里面加条目（含 `name` / `md5` / `tar_url`），并把 `netdiag.tar.gz` 放到 `local-repo/netdiag/`，否则首页看不到入口。`__SC_LAN_IP__` 占位符部署时要换成 `192.168.50.1`。

### 监控单实例机制

- `netdiag_monitor.sh` 开头用 `mkdir /var/run/netdiag.lock` 原子锁 + 锁内 pid 活性检查，重复拉起会自行退出；
- `netdiag_config.sh` 的 `dedupe_monitors()` 优先保留锁里 pid（主循环），杀掉其余；watchdog 每 5 分钟检查。
- `ps w` 里看到 3~4 个同名 `netdiag_monitor.sh` 是正常的（1 主循环 + 并发 ping 子 shell，PPid=主循环）；**只有 PPid=1 的进程多于 1 个才是重复实例**。

### 验证命令（全链路 curl）

```sh
B=http://192.168.50.1:9992
curl -s $B/Module_netdiag.html | grep -c 'cgi-bin/sc_api'      # URL 改写是否生效（应 >0；'/_api/' 残留应为 0）
curl -s $B/cgi-bin/sc_api/netdiag | head -c 200                # dbus 配置（GET + PATH_INFO）
curl -s "$B/cgi-bin/sc_temp?f=netdiag_status.json"             # 实时状态
curl -s "$B/cgi-bin/sc_temp?f=netdiag_events.json" | tail -3   # 事件日志
```

进程检查：`ps w | grep netdiag_monitor | grep -v grep`，主循环 PPid 应为 1 且唯一。

### 测试工具注意

`agent-browser`（本机浏览器自动化）自带一层本地代理，会把 `/cgi-bin/*` 请求全部打成 404、还缓存页面——**用它测路由器 CGI 不可信**。判断服务端问题一律用 curl 直连；浏览器渲染效果可以看，接口请求结果不要信它的。

### 误报 100% 丢包事故（watchdog 杀 ping 子进程）

症状：事件日志每 5 分钟整出现一组三个目标的「丢包100% 但平均延迟正常」（如 丢包100% 平均2.3ms），趋势图对应时刻冒出 100% 尖峰，看起来像 WAN 断流。

根因链：busybox ping 每包间隔实际按 1s 执行（`-i 0.3` 不生效），一轮 10 包 ≈ 10 秒占满整个采样周期 → watchdog（*/5 cron）整点触发时**必然**撞上正在运行的 ping 子进程 → 按进程名扫杀把 ping 子 shell 一起 kill -9 → busybox ping 被 SIGKILL 时**不输出统计行**（收到的包都在，逐包 time= 行在）→ parse_ping 找不到 `X% packet loss` 行时默认 loss=100 → 假事件 + 历史污染。

修复（两道防线，都已上线）：
1. `dedupe_monitors()` 只杀 `PPid=1` 的独立主循环实例，**绝不按进程名扫杀**（主循环的 ping 子进程 PPid=主循环，天然被排除）；
2. `parse_ping()` 统计行缺失时改用实际收包数推算丢包率（`loss=(CNT-recv)*100/CNT`），不再默认 100——即使 ping 被中断，收到的包照样计入。

判别真假丢包的口诀：**丢包100% 且平均延迟=0** → 真断流；**丢包100% 但平均延迟正常** → 采样被中断的误报。

### 浏览器缓存（iframe 陷阱）

小米后台的 `Ctrl+F5` 只强刷 80 端口的外层页面，**iframe 里 9992 端口的内容照旧用缓存**。可靠链路是：外层 iframe 的 src 自带 `?t=时间戳`（每次必新）→ 首页 HTML 每次全新 → 首页插件链接带 `?v=build_date`（`Module_Softcenter.asp` 模板 `href="/#{home_url}?v=#{build_date}"`）→ 点击插件必然加载新页面。**前提是从软中心首页点进去**；直接用书签访问无参数的 `Module_netdiag.html` 会一直命中浏览器里最老的缓存。排查缓存问题用无痕窗口最干净。

### 页面功能验证教训（滚动条事故）

滚动条拖动无效的根因是内联事件处理器 `oninput="nd_on_scroll(...)"` 与 JS 定义的函数名 `ndOnScroll` **大小写不一致**，内联处理器每次抛 ReferenceError 静默失败——滑块能动、图表不动、控制台无提示。修复后页面内联事件的函数名必须与 JS 定义逐字符一致。

两条铁律：
1. **页面交互必须用真实鼠标事件测试**（`mouse move → down → move → up`），只程序化调用处理函数（如直接 `ndOnScroll(40)`）验证不了事件绑定链路；且测试前要 `scrollIntoView` 让目标进入视口（自动化浏览器视口可能只有 ~566px，视口外坐标 `elementFromPoint` 返回 null，事件全部落空）。
2. 趋势图窗口定位用**距最新的偏移量**（`nd_view_off`），不要用绝对索引——历史满 `history_max` 后每轮截断头部，绝对索引会漂移；偏移模型下追加/截断时窗口语义稳定（滑块位置、off 不变，窗口随时间自然滑动）。

