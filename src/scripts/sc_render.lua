#!/usr/bin/lua
-- sc_render.lua [all|ModuleName ...]
-- Pre-renders KoolShare .asp pages (center + plugins) into static .html for our
-- private uhttpd on the LAN interface port 9992:
--   <% nvram_get("x"); %>  -> synthetic nvram value (nvram shim)
--   /_api/  -> /cgi-bin/sc_api/      /_temp/ -> /cgi-bin/sc_temp?f=
--   /_upload -> /cgi-bin/sc_upload   Module_x.asp -> Module_x.html
--   ASUS-only scripts/css -> local jquery + compatibility layer (res/sc_compat.*)
--   dataType jsonp -> json (local repo is plain JSON and same-origin)
local S = "/mnt/usb-XXXX/koolshare"
local WEBS = S .. "/webs"
local WWW = S .. "/www"

local function readfile(p)
  local f = io.open(p, "rb")
  if not f then return nil end
  local d = f:read("*a")
  f:close()
  return d
end

local function writefile(p, d)
  local f = io.open(p, "wb")
  if not f then return false end
  f:write(d)
  f:close()
  return true
end

local nvcache = {}
local function nvget(k)
  if nvcache[k] == nil then
    local p = io.popen(S .. "/bin/nvram get " .. k .. " 2>/dev/null", "r")
    local v = ""
    if p then v = p:read("*l") or ""; p:close() end
    v = v:gsub("[\r\n]", "")
    v = v:gsub("&", "&amp;"):gsub('"', "&quot;"):gsub("'", "&#39;"):gsub("<", "&lt;")
    nvcache[k] = v
  end
  return nvcache[k]
end

-- pure Lua plain find/replace (no pattern magic in needle)
local function replace_plain(s, find, repl)
  local out, i = {}, 1
  local fl = #find
  while true do
    local a, b = string.find(s, find, i, true)
    if not a then out[#out + 1] = string.sub(s, i); break end
    out[#out + 1] = string.sub(s, i, a - 1)
    out[#out + 1] = repl
    i = b + 1
  end
  return table.concat(out)
end

local function repo_label()
  local mode = ""
  local f = io.open(S .. "/conf/repo_mode", "r")
  if f then mode = (f:read("*l") or ""); f:close() end
  mode = mode:gsub("[%s\r\n]+", "")
  if mode == "local" then return "本地离线源" end
  if mode == "direct" then return "官方源 ipq64soft" end
  return "官方源 ipq64soft · CDN"
end

local function render(s)
  -- 1. nvram_get tags (double or single quotes, optional semicolon)
  s = s:gsub("<%%%s*nvram_get%s*%(%s*\"([^\"]+)\"%s*%);?%s*%%>", function(k) return nvget(k) end)
  s = s:gsub("<%%%s*nvram_get%s*%(%s*'([^']+)'%s*%);?%s*%%>", function(k) return nvget(k) end)
  -- cpu_core_num(): count processor lines in /proc/cpuinfo
  local ncores = "1"
  do
    local f = io.open("/proc/cpuinfo", "r")
    if f then
      local n = 0
      for line in f:lines() do if line:match("^processor%s*:") then n = n + 1 end end
      f:close()
      if n > 0 then ncores = tostring(n) end
    end
  end
  s = s:gsub("<%%%s*cpu_core_num%s*%(%s*%);?%s*%%>", ncores)

  -- 1b. every KoolShare page expects the ASUS <body id="app" skin="ASUSWRT">
  --     wrapper; older plugin pages (Aliddns, RebootHelper) omit it, which
  --     disables the #app[skin=ASUSWRT] and embedded Xiaomi theme rules.
  s = s:gsub("<body([^>]*)>", function(attrs)
    local a = attrs
    if not a:find('id%s*=%s*["\']?app["\']?') then
      a = ' id="app"' .. a
    end
    if not a:find('skin%s*=') then
      a = a .. ' skin="ASUSWRT"'
    end
    return "<body" .. a .. ">"
  end, 1)

  -- 2. drop ASUS-only script tags that do not exist on MiWiFi
  local drop_js = { "state.js", "popup.js", "help.js", "validator.js", "general.js", "form.js" }
  for _, n in ipairs(drop_js) do
    s = s:gsub("<script[^>]-src=\"/" .. n:gsub("%.", "%%.") .. "\"[^>]*>%s*</script>%s*", "")
  end

  -- 3. replace /js/jquery.js with local jquery + compat layer
  --    (?v= bumps force browsers to pick up updated compat assets; uhttpd sets no cache headers)
  local V = "20261222k"
  local compat_js = '<script type="text/javascript" src="/res/sc_compat.js?v=' .. V .. '"></script>'
  local jq_pat = "<script[^>]-src=\"/js/jquery%.js\"[^>]*>%s*</script>"
  local replaced = false
  s = s:gsub(jq_pat, function()
    replaced = true
    return '<script type="text/javascript" src="/res/jquery.min.js?v=' .. V .. '"></script>\n' .. compat_js
  end)
  if not replaced then
    s = s:gsub("</head>", '<script type="text/javascript" src="/res/jquery.min.js?v=' .. V .. '"></script>\n' .. compat_js .. '\n</head>', 1)
  end

  -- 4. stylesheets: swap the firmware's ASUS CSS links for local genuine copies in
  --    res/asus/ (Merlin GPL www styles + images). sc_compat.css is injected BEFORE
  --    them so ASUS rules win; sc_asus_fix.css is appended last to fix layout glue.
  --    Other ASUS-only stylesheets have no local copy and are dropped.
  local function swap_css(name, target)
    local esc = name:gsub("%.", "%%.")
    local found = false
    local pat = "<link[^>]-href=\"/?" .. esc .. "\"[^>]*>"
    s = s:gsub(pat, function(tag)
      found = true
      return (tag:gsub("href=\"/?" .. esc .. "\"", "href=\"" .. target .. "?v=" .. V .. "\"", 1))
    end)
    return found
  end
  local has_asus_css = swap_css("index_style.css", "/res/asus/index_style.css")
  if swap_css("form_style.css", "/res/asus/form_style.css") then has_asus_css = true end
  if swap_css("css/element.css", "/res/asus/css/element.css") then has_asus_css = true end
  for _, n in ipairs({ "usp_style.css", "css/difference.css" }) do
    local esc = n:gsub("%.", "%%.")
    s = s:gsub("<link[^>]-href=\"/?" .. esc .. "\"[^>]*>%s*", "")
  end
  local compat_link = '<link rel="stylesheet" type="text/css" href="/res/sc_compat.css?v=' .. V .. '" />\n'
  if has_asus_css then
    -- mark pages shown inside the MiWiFi admin iframe so sc_asus_fix.css can
    -- apply the white Xiaomi theme, and report the content height to the parent
    -- page so its white rounded card (#bd) can size the iframe automatically
    local embed_js = '<script>(function(){var d=document.documentElement,spDone=false;function mark(){d.className=(d.className?d.className+" ":"")+"sc-embedded";}try{if(window.self!==window.top)mark();}catch(e){mark();}if((" "+d.className+" ").indexOf(" sc-embedded ")===-1)return;function sp(){if(spDone||!document.body)return;spDone=true;try{var els=document.querySelectorAll("#FormTitle > tbody > tr > td > div:first-child");for(var i=0;i<els.length;i++){var el=els[i];if(!el.children.length&&!el.textContent.replace(/[\\s\\u00a0]/g,"")){el.className=(el.className?el.className+" ":"")+"sc-spacer";}}}catch(e){}}function r(){sp();try{var b=document.body;if(!b)return;var h=0,y=window.pageYOffset||0;for(var i=0;i<b.children.length;i++){var el=b.children[i],cs=window.getComputedStyle(el);if(cs.display==="none"||cs.position==="fixed")continue;var rect=el.getBoundingClientRect();if(rect.width===0&&rect.height===0)continue;var bottom=rect.bottom+y+(parseFloat(cs.marginBottom)||0);if(bottom>h)h=bottom;}if(h<1)return;window.parent.postMessage({type:"sc-height",height:Math.ceil(h)},"*");}catch(e){}}window.addEventListener("load",function(){r();setTimeout(r,80);setTimeout(r,350);});window.addEventListener("resize",r);document.addEventListener("DOMContentLoaded",r);setInterval(r,500);document.addEventListener("click",function(ev){var a=ev.target;while(a&&a!==document){if(a.tagName==="A"){var h=a.getAttribute("href")||"";if(/^(?:\\/|\\.\\/)?Module_[A-Za-z0-9_]+\\.html(?:[?#]|$)/.test(h)&&!/[?&]v=/.test(h)){a.setAttribute("href",h+(h.indexOf("?")>=0?"&":"?")+"v=' .. V .. '");}break;}a=a.parentNode;}},true);})();</script>'
    s = s:gsub("<head[^>]*>", function(h)
      return h .. '\n' .. embed_js
    end, 1)
    local injected = false
    s = s:gsub("<link[^>]-rel=\"stylesheet\"[^>]*>", function(tag)
      if injected then return tag end
      injected = true
      return compat_link .. tag
    end, 1)
    if not injected then
      s = s:gsub("<head[^>]*>", function(h) return h .. "\n" .. compat_link end, 1)
    end
    s = s:gsub("</head>", '<link rel="stylesheet" type="text/css" href="/res/sc_asus_fix.css?v=' .. V .. '" />\n<link rel="icon" href="data:," />\n</head>', 1)
  else
    s = s:gsub("</head>", compat_link .. '<link rel="icon" href="data:," />\n</head>', 1)
  end

  -- 5. API / temp / upload / module page URLs
  s = replace_plain(s, "/_api/", "/cgi-bin/sc_api/")
  s = replace_plain(s, '"/_api"', '"/cgi-bin/sc_api"')
  s = replace_plain(s, "/_temp/", "/cgi-bin/sc_temp?f=")
  s = replace_plain(s, "/_upload", "/cgi-bin/sc_upload")
  s = replace_plain(s, "/cpu_ram_status.asp", "/cgi-bin/sc_cpu_ram")
  s = s:gsub("Module_([%w_]+)%.asp", "Module_%1.html")
  -- Version every internal plugin-page link so browser cache cannot keep an
  -- old HTML page (with its old ?v= CSS link) after an update. This matters
  -- inside the MiWiFi iframe where a parent hard-refresh reloads the center
  -- dashboard, then clicking a plugin icon would otherwise hit cached HTML.
  s = s:gsub('href="([^"]-Module_[%w_]+%.html)"', function(h)
    if h:find("?", 1, true) then return 'href="' .. h .. '"' end
    return 'href="' .. h .. '?v=' .. V .. '"'
  end)
  s = s:gsub('href="res/softcenter%.css"', 'href="res/softcenter.css?v=' .. V .. '"')
  s = s:gsub('src="/res/softcenter%.js"', 'src="/res/softcenter.js?v=' .. V .. '"')
  s = s:gsub('src="res/softcenter%.js"', 'src="res/softcenter.js?v=' .. V .. '"')
  -- reload_Soft_Center() in softcenter.js goes to /Module_Softcenter.html with
  -- no query; override it after softcenter.js loads so the back arrow also
  -- fetches a fresh dashboard (and its fresh links).
  s = s:gsub('(src="/res/softcenter%.js%?v=' .. V .. '"%s*>%s*</script>)', '%1<script>window.reload_Soft_Center=function(){location.href="/Module_Softcenter.html?v=' .. V .. '";};</script>', 1)

  -- 6. local repo is plain JSON served same-origin, no JSONP wrapper
  s = s:gsub("dataType%s*:%s*\"jsonp\"", "dataType: \"json\"")
  s = s:gsub("dataType%s*:%s*'jsonp'", "dataType: 'json'")
  -- Some older plugin pages still point at retired plugin hosts; map them to
  -- our same-origin catalog proxy (which fetches the official ipq64 endpoint
  -- from the router, so the browser never hits cross-origin/CORS failures).
  s = s:gsub("https?://rogsoft%.homeassistant%.com/", "/cgi-bin/sc_repo/")
  -- Xiaomi firmware mounts USB disks under /mnt/, not ASUS /tmp/mnt/.
  s = s:gsub("'/tmp/mnt/' %+", "'/mnt/' +")
  -- Some plugins return backslash-escaped JSON in response.result; accept both.
  s = s:gsub("var result = JSON%.parse%(response%.result%)[^\r\n]*", function()
    return 'var result = response.result; try { result = JSON.parse(result); } catch (e) { try { result = JSON.parse(String(result).replace(/\\\\"/g, \'"\')); } catch (e2) { result = null; } }'
  end)

  -- 7. replace remote repo switch buttons with a static offline-source label
  local repo_btns = '<input type="button" value="使用官方直连" onclick="changeRepo(\'direct\')" /> <input type="button" value="使用 CDN" onclick="changeRepo(\'cdn\')" />'
  s = replace_plain(s, repo_btns, '<span style="color:#8fd6ff;font-size:12px;">' .. repo_label() .. '</span>')

  -- 8. optional remote push notice + ASUS favicon do not exist in offline mode
  s = s:gsub("notice_show%s*%(%s*%)%s*;", "void 0;")
  -- ASUS pages probe parent.isIE8; inside the MiWiFi iframe the parent is a
  -- different origin and the read throws SecurityError in the console.
  s = s:gsub("parent%.isIE8", "false")
  -- Same for parent.webWrapper (Tailscale): reading a property of the
  -- cross-origin MiWiFi parent throws and aborts its light-theme detection.
  s = s:gsub("window%.parent%.webWrapper", "false")
  s = s:gsub("parent%.webWrapper", "false")
  s = s:gsub("<link[^>]-href=\"images/favicon%.png\"[^>]*>%s*", "")

  -- 9. catalog is fetched through the router-side same-origin proxy (sc_repo):
  --    it talks to the official repo, caches the list and rewrites .asp -> .html.
  s = replace_plain(s, 'var remoteURL = repoUrl(json_app);', 'var remoteURL = "/cgi-bin/sc_repo" + json_app;')
  -- plugin icons are prefetched to $S/www/repo-icons by sc_icons.sh (same-origin, no browser egress)
  s = replace_plain(s, "repoUrl('/softcenter/softcenter/res/icon-' + item.name + '.png')", "'/repo-icons/icon-' + item.name + '.png'")
  s = replace_plain(s, '"/softcenter/app.json.js";', '"/softcenter/app.json.js?_=" + Date.now();')
  s = replace_plain(s, '"/softcenter/app_nousb.json.js";', '"/softcenter/app_nousb.json.js?_=" + Date.now();')
  return s
end

local function render_one(name)
  local src = WEBS .. "/Module_" .. name .. ".asp"
  local data = readfile(src)
  if not data then return false end
  local out = render(data)
  os.execute("mkdir -p " .. WWW)
  local ok = writefile(WWW .. "/Module_" .. name .. ".html", out)
  if ok then
    -- Compatibility: old KoolShare URLs use Module_<name>.asp. uhttpd has no
    -- rewrite rules and serves unknown extensions as octet-stream, so make
    -- Module_<name>.asp a directory: uhttpd 302s to .../ and serves index.html
    -- as text/html, which redirects to the rendered .html page.
    local redir = '<!doctype html><html lang="zh-CN"><meta charset="utf-8">'
      .. '<meta http-equiv="refresh" content="0; url=/Module_' .. name .. '.html">'
      .. '<script>location.replace("/Module_' .. name .. '.html"+location.search+location.hash);</script>'
      .. '<title>跳转中…</title><a href="/Module_' .. name .. '.html">打开页面</a></html>'
    os.execute("rm -rf " .. WWW .. "/Module_" .. name .. ".asp && mkdir -p " .. WWW .. "/Module_" .. name .. ".asp")
    writefile(WWW .. "/Module_" .. name .. ".asp/index.html", redir)
    print("rendered Module_" .. name .. ".html (" .. #out .. " bytes) + .asp redirect")
  end
  return ok
end

local arg = arg or {}
local target = arg[1] or "all"
if target == "all" then
  local p = io.popen("ls -1 " .. WEBS .. "/Module_*.asp 2>/dev/null", "r")
  if p then
    for line in p:lines() do
      local n = line:match("Module_([%w_]+)%.asp$")
      if n then render_one(n) end
    end
    p:close()
  end
else
  for i = 1, #arg do
    local n = arg[i]:gsub("^Module_", ""):gsub("%.asp$", "")
    render_one(n)
  end
end
