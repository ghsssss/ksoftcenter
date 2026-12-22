# ksoftcenter — 小米原厂固件上的 KoolShare 软件中心适配

在 **不改固件、不刷机、不动 USB 其它文件** 的前提下，把开源 KoolShare rogsoft 软件中心（ipq64，旧版 1.9.32 接口）迁到原厂 MiWiFi 的 USB 目录中运行，并嵌入小米管理后台。

## 一键安装 / 卸载（SSH）

SSH 登录路由器后直接执行：

```sh
curl -fsSL -o /tmp/install_sc.sh https://raw.githubusercontent.com/ghsssss/ksoftcenter/main/install_sc.sh && sh /tmp/install_sc.sh
```

一键卸载：

```sh
curl -fsSL -o /tmp/uninstall_sc.sh https://raw.githubusercontent.com/ghsssss/ksoftcenter/main/uninstall_sc.sh && sh /tmp/uninstall_sc.sh
```

脚本地址：

- 安装：https://raw.githubusercontent.com/ghsssss/ksoftcenter/main/install_sc.sh
- 卸载：https://raw.githubusercontent.com/ghsssss/ksoftcenter/main/uninstall_sc.sh

## 功能概览

- 软件中心运行在独立的 uhttpd（默认 `9992` 端口），使用 USB 上的 `koolshare` 目录。
- 通过 bind-mount 覆盖原厂 LuCI 的 `view/web` 与 `controller/web` 目录，在小米后台顶部增加“软件中心”入口和“软件中心 / 离线安装”二级菜单，无需修改只读固件。
- 嵌入小米后台时使用白色圆角卡片主题、iframe 高度自动上报；独立访问时保持 ASUSWRT 深色主题。
- 渲染层把插件 `.asp` 页面预渲染为 `.html`，提供 `sc_api`、`sc_repo`、`sc_temp`、`sc_upload`、`sc_cpu_ram` 等 CGI 兼容层。
- 适配层提供 `dbus`、`cru`、`nvram`、`service`、`skipd`、`perpctl`、`perpls`、`sc-endpoint` 等 shim。
- 安装/卸载脚本已适配本机路径；`USB2JFFS` 是华硕 `/jffs` 专用插件，会被目录过滤并在安装前拒绝。
- 修复了上游 `ks_app_install.sh` 下载重定向问题，并统一插件页链接版本号以避免 iframe 缓存旧页面。
- 提供单文件一键部署脚本 `install_sc.sh`（内嵌安装包）和配套一键卸载脚本 `uninstall_sc.sh`。

## 目录结构

```text
src/            适配层源码（bin / scripts / panel / res / miwifi / 启动脚本）
vendor/         上游 rogsoft 源码与 ASUSWRT 样式资源
tools/          build.py 与 install_sc.sh 头部模板
install_sc.sh   一键部署脚本（由 build.py 生成，内嵌 tar.gz）
uninstall_sc.sh 一键卸载脚本
build/          构建输出（已在 .gitignore 中忽略）
README.md
```

## 构建

需要 Python 3：

```sh
python tools/build.py
```

构建输出：

- `build/sc_koolshare.tar.gz`：软件中心核心文件（包含本地备用源与 frpc 插件包）
- `build/install_sc.sh` 与仓库根目录 `install_sc.sh`：同一个单文件一键部署脚本，内嵌 tar.gz

## 部署（一键安装）

SSH 登录路由器后直接执行（脚本地址）：

```sh
curl -fsSL -o /tmp/install_sc.sh https://raw.githubusercontent.com/ghsssss/ksoftcenter/main/install_sc.sh && sh /tmp/install_sc.sh
```

如果路由器没有 `curl`，也可以用 `wget`：

```sh
wget -O /tmp/install_sc.sh https://raw.githubusercontent.com/ghsssss/ksoftcenter/main/install_sc.sh && sh /tmp/install_sc.sh
```

也可以先在电脑上下载再上传：

```sh
scp install_sc.sh root@<router-ip>:/tmp/install_sc.sh
ssh root@<router-ip> "sh /tmp/install_sc.sh"
```

脚本会自动识别 `/mnt/usb-*` 挂载点（也可用 `SC_USB=/mnt/usb-xxxx` 指定），备份旧核心文件到 `/tmp`，解压核心文件到 `$USB/koolshare`，写入 `/data/sc_boot.sh` 并幂等注册 `firewall.sc_boot` 开机钩子，然后渲染页面、挂载小米后台 overlay、启动并校验 9992 服务。

说明：

- 只覆盖软件中心核心文件，保留 USB 上已安装的插件与配置目录。
- 脚本只包含软件中心本体，不包含具体插件包与用户配置。
- 脚本内的 USB 路径与 LAN IP 使用占位符，部署时按实际环境自动替换。
- 可重复执行，不会重复注册开机钩子。

## 卸载（一键卸载）

SSH 登录路由器后直接执行（脚本地址）：

```sh
curl -fsSL -o /tmp/uninstall_sc.sh https://raw.githubusercontent.com/ghsssss/ksoftcenter/main/uninstall_sc.sh && sh /tmp/uninstall_sc.sh
```

或者用 `wget` / 手动上传：

```sh
wget -O /tmp/uninstall_sc.sh https://raw.githubusercontent.com/ghsssss/ksoftcenter/main/uninstall_sc.sh && sh /tmp/uninstall_sc.sh

scp uninstall_sc.sh root@<router-ip>:/tmp/uninstall_sc.sh
ssh root@<router-ip> "sh /tmp/uninstall_sc.sh"
```

默认会：

1. 停止 9992 独立 Web 服务；
2. 先把整个 `$USB/koolshare` 备份为 `$USB/koolshare_backup_<时间>.tar.gz`；
3. 依次执行各插件自带的 `uninstall_*.sh`，并结束残留进程；
4. 卸载小米后台 LuCI overlay，恢复原厂界面；
5. 删除 `firewall.sc_boot`、`/data/sc_boot.sh`、带 `# sc:` 标记的定时任务和托管 DNS 转发配置；
6. 删除 `$USB/koolshare` 并清理临时文件。

可选参数：

- `--keep-data`：只移除系统集成与 9992 服务，保留 `$USB/koolshare` 目录及插件数据，不执行插件卸载脚本。
- `--no-backup`：完全卸载时跳过备份。
- `SC_USB=/mnt/usb-xxxx`：手动指定 USB 挂载点。

## 兼容性说明

- 仅适用于 aarch64 / 静态 / Go / 纯 shell 的 ipq64 插件；依赖华硕专有组件、内核模块或 TPROXY 的插件不适用。
- 本固件 busybox 较精简：`sleep` 不支持小数，`source` 不可用。
- 部分插件依赖梅林专有命令或内核模块，安装失败时会在安装日志中显示对应报错。
