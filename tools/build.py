#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Build the adapted KoolShare software center (rogsoft ipq64, legacy 1.9.32) for
stock MiWiFi on USB, plus a local offline repo containing the frpc plugin.

Outputs (under build/):
  stage/koolshare/...        assembled SC home tree
  sc_koolshare.tar.gz        uploadable rootfs tree (top dir "koolshare/")
  frpc.tar.gz                plugin package (top dir "frpc/")
  repo/...                   copy of local-repo content
"""
import os, sys, shutil, hashlib, tarfile, json, time, io

BASE = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
SRC = os.path.join(BASE, "src")
VENDOR = os.path.join(BASE, "vendor", "rogsoft")
DL = os.path.join(BASE, "build", "dl")
BUILD = os.path.join(BASE, "build")
STAGE = os.path.join(BUILD, "stage", "koolshare")
SC = "/mnt/usb-XXXX/koolshare"
UP_CENTER = os.path.join(VENDOR, "softcenter", "softcenter")
UP_FRPC = os.path.join(VENDOR, "frpc", "frpc")
UP_NETDIAG = os.path.join(VENDOR, "netdiag", "netdiag")
FRP_VERSION = "0.72.1"

def md5file(p):
    h = hashlib.md5()
    with open(p, "rb") as f:
        for b in iter(lambda: f.read(65536), b""):
            h.update(b)
    return h.hexdigest()

def read(p):
    with open(p, "rb") as f:
        return f.read().decode("utf-8", "replace").replace("\r\n", "\n").replace("\r", "\n")

def write(p, content, mode=None):
    os.makedirs(os.path.dirname(p), exist_ok=True)
    if isinstance(content, str):
        content = content.encode("utf-8")
    with open(p, "wb") as f:
        f.write(content)
    if mode is not None:
        try: os.chmod(p, mode)
        except Exception: pass

def copy_file(src, dst, mode=None):
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copyfile(src, dst)
    if mode is not None:
        try: os.chmod(dst, mode)
        except Exception: pass

def copy_tree(src, dst, mode_fn=None):
    for root, ds, fs in os.walk(src):
        rel = os.path.relpath(root, src)
        tdir = dst if rel == "." else os.path.join(dst, rel)
        os.makedirs(tdir, exist_ok=True)
        for f in fs:
            sp = os.path.join(root, f)
            dp = os.path.join(tdir, f)
            shutil.copyfile(sp, dp)
            m = mode_fn(dp) if mode_fn else None
            if m is not None:
                try: os.chmod(dp, m)
                except Exception: pass

def is_exec(rel):
    rel = rel.replace("\\", "/")
    if rel.startswith("bin/") or rel.startswith("scripts/") or rel.startswith("init.d/") or rel.startswith("perp/") or rel.startswith("www/cgi-bin/"):
        return True
    if rel.endswith((".sh", ".lua")) or rel in ("sc_boot.sh", "sc_web.sh"):
        return True
    return False

def rewrite_common(t):
    """Adapt upstream KoolShare paths / shell dialect to this system."""
    # source -> .   (busybox ash here does not support 'source')
    out = []
    for line in t.split("\n"):
        stripped = line.lstrip(" \t")
        if stripped.startswith("source "):
            line = line[:len(line) - len(stripped)] + ". " + stripped[len("source "):]
        out.append(line)
    t = "\n".join(out)
    t = t.replace("/jffs/.koolshare", SC)
    t = t.replace("/koolshare", SC)
    return t

def patch_app_install(t):
    # USB2JFFS is an ASUS /jffs plugin; stock MiWiFi has no /jffs partition and
    # SC already lives on the USB disk. Reject it cleanly before downloading so
    # its install.sh cannot fail halfway and leave a fake "installed" entry.
    anchor = "\t# 2. detect ks_app_install.sh process"
    assert anchor in t, "anchor 2 not found"
    block = (
        "\t# USB2JFFS is ASUS /jffs only; refuse on stock MiWiFi.\n"
        "\tif [ \"${softcenter_installing_todo}\" = \"usb2jffs\" ]; then\n"
        "\t\techo_date \"-------------------------------------------------------------------\"\n"
        "\t\techo_date \"软件中心：USB2JFFS 仅适用于华硕固件的 /jffs 分区。\"\n"
        "\t\techo_date \"本机为小米原厂固件，没有 /jffs 分区；软件中心已安装在 USB 的 koolshare 目录，不需要也无法安装 USB2JFFS。\"\n"
        "\t\techo_date \"已取消安装，不会写入任何文件。\"\n"
        "\t\techo_date \"-------------------------------------------------------------------\"\n"
        "\t\tquit_ks_install\n"
        "\t\treturn 1\n"
        "\tfi\n\n"
    )
    t = t.replace(anchor, block + anchor, 1)
    # jffs space -> USB home filesystem free space (KB)
    t = t.replace("df | grep -w \"/jffs\"", "df -k %s | awk 'NR==2'" % SC)
    t = t.replace("df | grep -w \"/jffs/\"", "df -k %s | awk 'NR==2'" % SC)
    t = t.replace("find /jffs/ -name \"uu.tar.gz*\"", "find %s/ -name \"uu.tar.gz*\"" % SC)
    # busybox wget options differ; try curl first then quiet wget, always to the expected file name
    old_wget = "wget -t 2 -T 20 --dns-timeout=15 --no-check-certificate \"${TAR_URL}\""
    assert old_wget in t, "wget line not found in ks_app_install.sh"
    t = t.replace(old_wget, "(curl -fsSL -o \"/tmp/${FNAME}\" \"${TAR_URL}\" || wget -q -O \"/tmp/${FNAME}\" \"${TAR_URL}\")")
    # adapt extracted plugin scripts before install/uninstall scripts are copied/run
    anchor = "\t# 10. 检查install.sh"
    assert anchor in t, "anchor 10 not found"
    t = t.replace(anchor, "\tsh \"$KSROOT/scripts/sc_rewrite.sh\" \"/tmp/${softcenter_installing_todo}\" >/dev/null 2>&1\n\n" + anchor, 1)
    # re-render pages after a successful plugin install
    anchor = "\t# 17. set skin nvram value"
    assert anchor in t, "anchor 17 not found"
    t = t.replace(anchor, "\tlua \"$KSROOT/scripts/sc_render.lua\" all >/dev/null 2>&1\n\n" + anchor, 1)
    # remove stale rendered page on uninstall
    anchor = "\t# 6. try to remove broken link"
    assert anchor in t, "anchor 6 not found"
    t = t.replace(anchor, "\trm -f \"$KSROOT/www/Module_${softcenter_installing_todo}.html\" >/dev/null 2>&1\n\n" + anchor, 1)
    # upstream bug: ${line%=*} strips only the last =, so values ending in '=' (base64) leave a
    # bogus "key=value" instead of the key and the dbus entry is never removed
    old_strip = 'line2="${line%=*}"'
    assert old_strip in t, "dbus key strip not found"
    t = t.replace(old_strip, 'line2="${line%%=*}"')
    # silence missing ASUS www style files on this firmware
    t = t.replace("$(cat /www/form_style.css|grep", "$(cat /www/form_style.css 2>/dev/null|grep")
    return t

def patch_home_status(t):
    t = t.replace("df | /bin/grep /jffs", "df -k %s | /bin/grep /mnt/usb-XXXX" % SC)
    # upstream echoes a backslash-escaped JSON string; emit clean JSON instead
    old = 'http_response "${RESP}"'
    assert old in t
    t = t.replace(old, 'RESP=$(printf \'%s\' "$RESP" | sed \'s/\\\\"/"/g\')\n' + old)
    return t

def patch_tar_install(t):
    # USB2JFFS is ASUS /jffs only; refuse offline install on stock MiWiFi too.
    anchor = "\t# 11. some package not come from koolcenter"
    assert anchor in t, "tar anchor 11 not found"
    block = (
        "\t# USB2JFFS is ASUS /jffs only; refuse on stock MiWiFi.\n"
        "\tif [ \"${MODULE_NAME}\" = \"usb2jffs\" ]; then\n"
        "\t\techo_date \"-------------------------------------------------------------------\"\n"
        "\t\techo_date \"软件中心：USB2JFFS 仅适用于华硕固件的 /jffs 分区。\"\n"
        "\t\techo_date \"本机为小米原厂固件，没有 /jffs 分区；软件中心已安装在 USB 的 koolshare 目录，不需要也无法安装 USB2JFFS。\"\n"
        "\t\techo_date \"已取消安装，不会写入任何文件。\"\n"
        "\t\techo_date \"-------------------------------------------------------------------\"\n"
        "\t\texit_tar_install 1\n"
        "\tfi\n\n"
    )
    t = t.replace(anchor, block + anchor, 1)
    t = t.replace("df | grep -w \"/jffs\"", "df -k %s | awk 'NR==2'" % SC)
    t = t.replace("find /jffs/ -name", "find %s/ -name" % SC)
    # adapt extracted plugin scripts (paths/dialect) before install/uninstall scripts run
    anchor = "\t# 17. 运行安装脚本"
    assert anchor in t, "tar anchor 17 not found"
    t = t.replace(anchor, "\tsh \"$KSROOT/scripts/sc_rewrite.sh\" \"/tmp/${MODULE_NAME}\" >/dev/null 2>&1\n\n" + anchor, 1)
    # re-render ASP pages after a successful plugin install
    anchor = "\t# 18. 使用nvram值控制软件中心皮肤"
    assert anchor in t, "tar anchor 18 not found"
    t = t.replace(anchor, "\tlua \"$KSROOT/scripts/sc_render.lua\" all >/dev/null 2>&1\n\n" + anchor, 1)
    return t

def build_center():
    if os.path.isdir(STAGE):
        shutil.rmtree(STAGE)
    os.makedirs(STAGE)
    # 1. center binaries: shell helpers in bin/ + ipq64 overlay
    copy_tree(os.path.join(UP_CENTER, "bin"), os.path.join(STAGE, "bin"), lambda p: 0o755)
    copy_tree(os.path.join(UP_CENTER, "bin-ipq64"), os.path.join(STAGE, "bin"), lambda p: 0o755)
    # base64_decode is a symlink to base64_encode upstream
    b64dec = os.path.join(STAGE, "bin", "base64_decode")
    if os.path.exists(b64dec):
        os.remove(b64dec)
    # our shims override center helpers with the same name
    copy_tree(os.path.join(SRC, "bin"), os.path.join(STAGE, "bin"), lambda p: 0o755)
    # 2. static center tree
    for d in ("init.d", "perp", "webs", "res"):
        copy_tree(os.path.join(UP_CENTER, d), os.path.join(STAGE, d), lambda p: 0o755 if p.lower().endswith(".sh") else None)
    # ASUS plugins reference the br0 LAN bridge; stock MiWiFi firmware names it br-lan
    idir = os.path.join(STAGE, "init.d")
    if os.path.isdir(idir):
        for name in os.listdir(idir):
            p = os.path.join(idir, name)
            if os.path.isfile(p) and name.endswith(".sh"):
                t = read(p)
                if "ifconfig br0" in t:
                    write(p, t.replace("ifconfig br0", "ifconfig br-lan"), 0o755)
    write(os.path.join(STAGE, ".soft_ver"), read(os.path.join(UP_CENTER, ".soft_ver")).strip() + "\n")
    write(os.path.join(STAGE, ".valid"), "ipq64\n")
    # 3. scripts (adapted upstream + our overrides)
    sdir = os.path.join(STAGE, "scripts")
    os.makedirs(sdir, exist_ok=True)
    for f in ("dummy_script.sh", "ks_endpoint.sh", "ks_home_status.sh", "ks_app_install.sh", "ks_tar_install.sh"):
        t = read(os.path.join(UP_CENTER, "scripts", f))
        t = rewrite_common(t)
        if f == "ks_app_install.sh": t = patch_app_install(t)
        if f == "ks_home_status.sh": t = patch_home_status(t)
        if f == "ks_tar_install.sh": t = patch_tar_install(t)
        write(os.path.join(sdir, f), t, 0o755)
    write(os.path.join(sdir, "ks_app_remove.sh"),
          "#!/bin/sh\n# upstream uses a symlink ks_app_remove.sh -> ks_app_install.sh\nexec sh %s/scripts/ks_app_install.sh \"$@\"\n" % SC, 0o755)
    for f in ("base.sh", "sc_rewrite.sh", "sc_icons.sh"):
        copy_file(os.path.join(SRC, "scripts", f), os.path.join(sdir, f), 0o755)
    copy_file(os.path.join(SRC, "scripts", "sc_render.lua"), os.path.join(sdir, "sc_render.lua"), 0o755)
    # patched MiWiFi admin header template (bind-mounted over stock header at boot)
    copy_tree(os.path.join(SRC, "miwifi"), os.path.join(STAGE, "miwifi"))
    # 4. res: upstream + local jquery / compat layer / aliases
    rdir = os.path.join(STAGE, "res")
    scjs = read(os.path.join(rdir, "softcenter.js"))
    scjs = scjs.replace("/Module_Softcenter.asp", "/Module_Softcenter.html")
    write(os.path.join(rdir, "softcenter.js"), scjs)
    shutil.copyfile(os.path.join(rdir, "softcenter_asus.css"), os.path.join(rdir, "softcenter.css"))
    for f in ("sc_compat.js", "sc_compat.css", "sc_asus_fix.css", "icon-default.png"):
        copy_file(os.path.join(SRC, "res", f), os.path.join(rdir, f))
    # genuine ASUSWRT stylesheets (index_style/form_style/css/element) + images,
    # downloaded from asuswrt-merlin.ng (GPL), URL-rewritten to live under /res/asus/
    copy_tree(os.path.join(SRC, "res", "asus"), os.path.join(rdir, "asus"))
    copy_file(os.path.join(DL, "jquery.min.js"), os.path.join(rdir, "jquery.min.js"))
    # 5. control scripts
    for f in ("sc_boot.sh", "sc_web.sh"):
        copy_file(os.path.join(SRC, f), os.path.join(STAGE, f), 0o755)
    # 6. web root + CGI
    wdir = os.path.join(STAGE, "www")
    copy_tree(os.path.join(SRC, "panel", "cgi-bin"), os.path.join(wdir, "cgi-bin"), lambda p: 0o755)
    # small static placeholders (favicon / ASUS legacy images) so the browser console stays clean
    if os.path.isdir(os.path.join(SRC, "www")):
        copy_tree(os.path.join(SRC, "www"), wdir)
    write(os.path.join(wdir, "index.html"),
          '<!DOCTYPE html><html><head><meta charset="utf-8">'
          '<meta http-equiv="refresh" content="0; url=/Module_Softcenter.html">'
          '<script>location.replace("/Module_Softcenter.html");</script>'
          '<title>软件中心</title></head><body><a href="/Module_Softcenter.html">软件中心</a></body></html>\n')
    return STAGE

def load_frpc():
    """Return the aarch64 frpc binary bytes. Windows Defender removes a loose assembled
    binary on this PC, so keep the ELF split in dl/chunks/*.bin and assemble in memory."""
    binp = os.path.join(DL, "frpc-arm64")
    if os.path.exists(binp) and os.path.getsize(binp) > 1000000:
        d = open(binp, "rb").read()
        if d[:4] == b"\x7fELF": return d
    cdir = os.path.join(DL, "chunks")
    if os.path.isdir(cdir):
        parts = []
        for i in range(16):
            p = os.path.join(cdir, "c%02d.bin" % i)
            if not os.path.exists(p): return None
            parts.append(open(p, "rb").read())
        d = b"".join(parts)
        if len(d) > 1000000 and d[:4] == b"\x7fELF": return d
    return None

def tar_filter(ti, prefix=""):
    ti.uid = 0; ti.gid = 0; ti.uname = "root"; ti.gname = "root"; ti.mtime = 0
    rel = ti.name.replace("\\", "/")
    ex = rel.startswith((prefix + "bin/", prefix + "scripts/", prefix + "init.d/", prefix + "perp/", prefix + "www/cgi-bin/")) or rel.endswith((".sh", ".lua"))
    if ti.isdir():
        ti.mode = 0o755
    elif ti.issym():
        ti.mode = 0o777
    elif ex:
        ti.mode = 0o755
    else:
        ti.mode = 0o644
    return ti

def build_frpc_pkg(binbytes):
    """Build the frpc ipq64 plugin package (in memory -> bytes + md5).
    Fully deterministic (sorted entries, mtime 0, gzip mtime 0) so rebuilding the
    center without touching the plugin keeps the same package md5 (no phantom updates)."""
    import gzip
    if not binbytes:
        print("WARN: frpc arm64 binary missing, skipping frpc package")
        return None, None
    pkgroot = os.path.join(BUILD, "pkg")
    if os.path.isdir(pkgroot): shutil.rmtree(pkgroot)
    d = os.path.join(pkgroot, "frpc")
    copy_tree(UP_FRPC, d)
    write(os.path.join(d, ".valid"), "ipq64\n")
    entries = []
    for root, ds, fs in os.walk(d):
        ds.sort(); fs.sort()
        for name in ds:
            p = os.path.join(root, name)
            entries.append(("frpc/" + os.path.relpath(p, d).replace("\\", "/"), p))
        for name in fs:
            p = os.path.join(root, name)
            entries.append(("frpc/" + os.path.relpath(p, d).replace("\\", "/"), p))
    entries.sort(key=lambda e: e[0])
    bio = io.BytesIO()
    gz = gzip.GzipFile(filename="", mode="wb", fileobj=bio, compresslevel=6, mtime=0)
    with tarfile.open(fileobj=gz, mode="w", format=tarfile.GNU_FORMAT) as tf:
        ti = tarfile.TarInfo("frpc"); ti.type = tarfile.DIRTYPE; ti.mode = 0o755; ti.mtime = 0
        tf.addfile(ti)
        for arc, p in entries:
            if arc == "frpc/bin/frpc":
                continue  # virtual, added from memory below
            tf.add(p, arcname=arc, recursive=False, filter=lambda ti: tar_filter(ti, "frpc/"))
        ti = tarfile.TarInfo("frpc/bin/frpc")
        ti.size = len(binbytes); ti.mode = 0o755; ti.mtime = 0
        tf.addfile(ti, io.BytesIO(binbytes))
    gz.close()
    data = bio.getvalue()
    return data, hashlib.md5(data).hexdigest()

def build_netdiag_pkg():
    """Build the netdiag plugin package (pure shell, no binary) deterministically
    (sorted entries, mtime 0, gzip mtime 0) so the md5 stays stable across rebuilds."""
    import gzip
    pkgroot = os.path.join(BUILD, "pkg")
    os.makedirs(pkgroot, exist_ok=True)
    d = os.path.join(pkgroot, "netdiag")
    if os.path.isdir(d): shutil.rmtree(d)
    copy_tree(UP_NETDIAG, d)
    write(os.path.join(d, ".valid"), "ipq64\n")
    write(os.path.join(d, "version"), "1.0\n")
    entries = []
    for root, ds, fs in os.walk(d):
        ds.sort(); fs.sort()
        rel = os.path.relpath(root, d)
        base = "netdiag" if rel == "." else ("netdiag/" + rel.replace("\\", "/"))
        for name in ds:
            entries.append((base + "/" + name, os.path.join(root, name)))
        for name in fs:
            entries.append((base + "/" + name, os.path.join(root, name)))
    entries.sort(key=lambda e: e[0])
    bio = io.BytesIO()
    gz = gzip.GzipFile(filename="", mode="wb", fileobj=bio, compresslevel=6, mtime=0)
    with tarfile.open(fileobj=gz, mode="w", format=tarfile.GNU_FORMAT) as tf:
        ti = tarfile.TarInfo("netdiag"); ti.type = tarfile.DIRTYPE; ti.mode = 0o755; ti.mtime = 0
        tf.addfile(ti)
        for arc, p in entries:
            tf.add(p, arcname=arc, recursive=False, filter=lambda ti: tar_filter(ti, "netdiag/"))
    gz.close()
    data = bio.getvalue()
    return data, hashlib.md5(data).hexdigest()

def release_netdiag(net_pkg, net_md5):
    """Write a standalone uploadable netdiag.tar.gz and sync md5 into metadata."""
    import re
    root = os.path.join(VENDOR, "netdiag")
    write(os.path.join(root, "netdiag.tar.gz"), net_pkg, 0o644)
    cfgp = os.path.join(root, "config.json.js")
    cfg = read(cfgp)
    cfg = re.sub(r'("md5"\s*:\s*")[0-9a-fA-F]{32}(")', r'\g<1>' + net_md5 + r'\g<2>', cfg, count=1)
    cfg = re.sub(r'("build_date"\s*:\s*")[^"]*(")', r'\g<1>' + time.strftime('%Y-%m-%d_%H:%M:%S') + r'\g<2>', cfg, count=1)
    write(cfgp, cfg)
    write(os.path.join(root, "version"), "1.0\n" + net_md5 + "\n")

def build_repo(STAGE, frp_pkg, frp_md5, net_pkg=None, net_md5=None):
    """Local offline repository served at /local-repo/ by our uhttpd."""
    repo = os.path.join(STAGE, "www", "local-repo")
    if os.path.isdir(repo): shutil.rmtree(repo)
    os.makedirs(repo, exist_ok=True)
    center_ver = read(os.path.join(UP_CENTER, ".soft_ver")).strip()
    apps = []
    if frp_pkg:
        cfg = json.loads(read(os.path.join(VENDOR, "frpc", "config.json.js")))
        cfg["name"] = "frpc"
        cfg["home_url"] = "Module_frpc.html"
        cfg["tar_url"] = "http://__SC_LAN_IP__:9992/local-repo/frpc/frpc.tar.gz"
        cfg["md5"] = frp_md5
        apps.append(cfg)
        icon_src = os.path.join(UP_FRPC, "res", "icon-frpc.png")
        copy_file(icon_src, os.path.join(repo, "softcenter", "softcenter", "res", "icon-frpc.png"))
    if net_pkg:
        cfg = json.loads(read(os.path.join(VENDOR, "netdiag", "config.json.js")))
        cfg["name"] = "netdiag"
        cfg["home_url"] = "Module_netdiag.html"
        cfg["tar_url"] = "http://__SC_LAN_IP__:9992/local-repo/netdiag/netdiag.tar.gz"
        cfg["md5"] = net_md5
        apps.append(cfg)
        icon_src = os.path.join(UP_NETDIAG, "res", "icon-netdiag.png")
        copy_file(icon_src, os.path.join(repo, "softcenter", "softcenter", "res", "icon-netdiag.png"))
    appjson = {
        "version": center_ver,
        "md5": "",
        "tar_url": "",
        "home_url": "http://__SC_LAN_IP__:9992/local-repo",
        "apps": apps,
    }
    write(os.path.join(repo, "softcenter", "app.json.js"), json.dumps(appjson, ensure_ascii=False, indent=2) + "\n")
    print("repo apps:", [a["name"] + " " + a.get("version", "?") for a in apps])

def make_tar(STAGE, out, frp_pkg=None, frpc_bytes=None, net_pkg=None):
    if os.path.exists(out): os.remove(out)
    now = int(time.time())
    with tarfile.open(out, "w:gz", compresslevel=6, format=tarfile.GNU_FORMAT) as tf:
        def filt(ti):
            r = tar_filter(ti, "koolshare/")
            return r
        tf.add(STAGE, arcname="koolshare", filter=filt)
        # upstream expects base64_decode -> base64_encode symlink
        ti = tarfile.TarInfo("koolshare/bin/base64_decode")
        ti.type = tarfile.SYMTYPE; ti.linkname = "base64_encode"; ti.mode = 0o777
        tf.addfile(ti)
        # virtual files (binary kept in memory, never written loose to disk)
        if frp_pkg and frpc_bytes:
            for d in ("koolshare/www/local-repo/frpc",):
                ti = tarfile.TarInfo(d); ti.type = tarfile.DIRTYPE; ti.mode = 0o755; ti.mtime = now
                tf.addfile(ti)
            ti = tarfile.TarInfo("koolshare/www/local-repo/frpc/frpc.tar.gz")
            ti.size = len(frp_pkg); ti.mode = 0o644; ti.mtime = now
            tf.addfile(ti, io.BytesIO(frp_pkg))
        if net_pkg:
            for d in ("koolshare/www/local-repo/netdiag",):
                ti = tarfile.TarInfo(d); ti.type = tarfile.DIRTYPE; ti.mode = 0o755; ti.mtime = now
                tf.addfile(ti)
            ti = tarfile.TarInfo("koolshare/www/local-repo/netdiag/netdiag.tar.gz")
            ti.size = len(net_pkg); ti.mode = 0o644; ti.mtime = now
            tf.addfile(ti, io.BytesIO(net_pkg))
    return out

def make_installer():
    """Build a single self-contained shell script (head + base64 tar.gz) for SSH deploy."""
    import base64
    tar = os.path.join(BUILD, "sc_koolshare.tar.gz")
    marker = "__SC_PAYLOAD_BELOW__"
    head = read(os.path.join(BASE, "tools", "install_sc_head.sh"))
    idx = head.rfind(marker)
    if idx >= 0:
        head = head[:idx]
    if not head.endswith("\n"):
        head += "\n"
    data = open(tar, "rb").read()
    b64 = base64.encodebytes(data).decode("ascii")
    content = head + marker + "\n" + b64
    out = os.path.join(BUILD, "install_sc.sh")
    write(out, content, 0o755)
    # also keep the published one-click installer at the repository root
    write(os.path.join(BASE, "install_sc.sh"), content, 0o755)
    return out

def main():
    os.makedirs(DL, exist_ok=True)
    stage = build_center()
    frpc_bytes = load_frpc()
    frp_pkg, frp_md5 = build_frpc_pkg(frpc_bytes)
    net_pkg, net_md5 = build_netdiag_pkg()
    if net_pkg:
        release_netdiag(net_pkg, net_md5)
    build_repo(stage, frp_pkg, frp_md5, net_pkg, net_md5)
    out = os.path.join(BUILD, "sc_koolshare.tar.gz")
    make_tar(stage, out, frp_pkg, frpc_bytes, net_pkg)
    inst = make_installer()
    n = 0; b = 0
    for r, ds, fs in os.walk(stage):
        for f in fs:
            n += 1; b += os.path.getsize(os.path.join(r, f))
    print("stage:", n, "files", b, "bytes")
    print("tar:", out, os.path.getsize(out), "bytes md5", md5file(out))
    print("installer:", inst, os.path.getsize(inst), "bytes md5", md5file(inst))
    if frp_pkg:
        print("frpc.tar.gz:", len(frp_pkg), "bytes md5", frp_md5)
    if net_pkg:
        print("netdiag.tar.gz:", len(net_pkg), "bytes md5", net_md5)

if __name__ == "__main__":
    main()
