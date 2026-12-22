<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">
<html xmlns="http://www.w3.org/1999/xhtml">
<head>
<!-- plugin version: 1.0 -->
<meta http-equiv="X-UA-Compatible" content="IE=Edge"/>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />
<meta HTTP-EQUIV="Pragma" CONTENT="no-cache"/>
<meta HTTP-EQUIV="Expires" CONTENT="-1"/>
<title>软件中心 - 网络丢包诊断</title>
<link rel="stylesheet" type="text/css" href="index_style.css" />
<link rel="stylesheet" type="text/css" href="form_style.css" />
<link rel="stylesheet" type="text/css" href="css/element.css" />
<link rel="stylesheet" type="text/css" href="res/softcenter.css" />
<script type="text/javascript" src="/js/jquery.js"></script>
<script type="text/javascript" src="/res/softcenter.js"></script>
<style type="text/css">
#app {
	--nd-radius: 8px;
	--nd-panel-bg: transparent;
	--nd-accent: #4cb5ff;
	--nd-accent-strong: #1b6f8a;
	--nd-accent-soft: rgba(37,128,232,.18);
	--nd-accent-border: rgba(76,181,255,.45);
	--nd-surface: rgba(0,0,0,.22);
	--nd-surface-alt: rgba(0,0,0,.28);
	--nd-border: rgba(255,255,255,.14);
	--nd-text: #f0f4f8;
	--nd-muted: #b8c7d4;
	--nd-input-bg: rgba(15,22,26,.68);
	--nd-input-border: rgba(255,255,255,.2);
	--nd-input-text: #f8fafc;
	--nd-ok: #22c55e;
	--nd-warn: #f0ad4e;
	--nd-err: #ef4444;
	--nd-shadow: 0 2px 10px rgba(0,0,0,.18);
}
#app[skin="ROG"]{--nd-radius:0;--nd-panel-bg:rgba(18,18,22,.9);--nd-accent:#ff3535;--nd-accent-strong:#cf0a2c;--nd-accent-soft:rgba(255,53,53,.12);--nd-accent-border:rgba(255,53,53,.48);--nd-surface:rgba(255,255,255,.06);--nd-surface-alt:rgba(0,0,0,.36);--nd-border:rgba(255,255,255,.12);--nd-text:#f2f2f2;--nd-muted:#b3b3b3;--nd-input-bg:rgba(12,12,15,.85);--nd-input-border:rgba(255,255,255,.18);--nd-input-text:#fff;--nd-ok:#00d68f;--nd-shadow:0 2px 12px rgba(0,0,0,.35);}
#app[skin="TS"],#app[skin="TX"]{--nd-radius:4px;--nd-accent:#2ed9c3;--nd-accent-strong:#158f80;--nd-accent-soft:rgba(46,217,195,.14);--nd-accent-border:rgba(46,217,195,.45);--nd-surface:rgba(0,0,0,.32);--nd-surface-alt:rgba(0,0,0,.44);--nd-border:rgba(46,217,195,.24);--nd-text:#eef6f7;--nd-muted:#a6bcc0;--nd-ok:#2ed9c3;--nd-input-bg:rgba(10,14,18,.82);--nd-input-border:rgba(46,217,195,.3);}
#app[skin="TUF"]{--nd-radius:0;--nd-accent:#ff9e1b;--nd-accent-strong:#a87616;--nd-accent-soft:rgba(255,158,27,.14);--nd-accent-border:rgba(255,158,27,.5);--nd-surface:rgba(84,86,90,.22);--nd-surface-alt:rgba(28,28,29,.86);--nd-border:rgba(255,255,255,.12);--nd-text:#ebebeb;--nd-muted:#b3b3b3;--nd-ok:#00d5ff;--nd-input-bg:rgba(18,18,20,.9);--nd-input-border:rgba(255,255,255,.18);}
#app.nd-ui-light{--nd-panel-bg:transparent;--nd-accent:#006ce1;--nd-accent-strong:#0058b8;--nd-accent-soft:rgba(0,108,225,.1);--nd-accent-border:rgba(0,108,225,.36);--nd-surface:rgba(255,255,255,.96);--nd-surface-alt:#ffffff;--nd-border:#dcdcdc;--nd-text:#1e293b;--nd-muted:#546273;--nd-input-bg:#fff;--nd-input-border:#cbd5e1;--nd-input-text:#0f172a;--nd-ok:#16a34a;--nd-shadow:0 2px 10px rgba(15,23,42,.06);}

#nd_wrap{color:var(--nd-text);padding:4px 2px 24px;font-family:var(--nd-font,"Segoe UI",Arial,sans-serif);}
.nd-card{background:var(--nd-surface);border:1px solid var(--nd-border);border-radius:var(--nd-radius);box-shadow:var(--nd-shadow);padding:16px 18px;margin-bottom:16px;}
.nd-card h2{font-size:15px;margin:0 0 12px;font-weight:600;color:var(--nd-text);display:flex;align-items:center;gap:8px;}
.nd-card h2 .nd-bar{width:3px;height:15px;background:var(--nd-accent);border-radius:2px;display:inline-block;}
.nd-hd{display:flex;align-items:center;justify-content:space-between;flex-wrap:wrap;gap:10px;margin-bottom:14px;}
.nd-hd .nd-badges{display:flex;gap:8px;flex-wrap:wrap;}
.nd-badge{font-size:11px;padding:3px 9px;border-radius:999px;background:var(--nd-accent-soft);border:1px solid var(--nd-accent-border);color:var(--nd-text);}
.nd-dot{display:inline-block;width:9px;height:9px;border-radius:50%;background:var(--nd-muted);margin-right:6px;vertical-align:middle;}
.nd-dot.on{background:var(--nd-ok);box-shadow:0 0 6px var(--nd-ok);}
.nd-back{font-size:12px;color:var(--nd-accent);text-decoration:none;cursor:pointer;}
.nd-row{display:flex;gap:12px;flex-wrap:wrap;align-items:flex-end;}
.nd-field{display:flex;flex-direction:column;gap:5px;min-width:110px;flex:1;}
.nd-field label{font-size:12px;color:var(--nd-muted);}
.nd-field input,.nd-field select,.nd-num{background:var(--nd-input-bg);border:1px solid var(--nd-input-border);border-radius:5px;color:var(--nd-input-text);padding:7px 9px;font-size:13px;width:100%;box-sizing:border-box;}
.nd-field input:focus,.nd-field select:focus{outline:none;border-color:var(--nd-accent);}
.nd-btn{background:var(--nd-accent-strong);border:1px solid var(--nd-accent);color:#fff;border-radius:5px;padding:8px 16px;font-size:13px;cursor:pointer;transition:.15s;}
.nd-btn:hover{filter:brightness(1.12);}
.nd-btn.ghost{background:transparent;color:var(--nd-accent);}
.nd-btn.sm{padding:5px 11px;font-size:12px;}
.nd-btn.danger{background:transparent;border-color:var(--nd-err);color:var(--nd-err);}
.nd-targets{width:100%;border-collapse:collapse;font-size:13px;}
.nd-targets th{text-align:left;font-size:11px;color:var(--nd-muted);font-weight:500;padding:5px 6px;border-bottom:1px solid var(--nd-border);}
.nd-targets td{padding:5px 6px;border-bottom:1px solid var(--nd-border);}
.nd-targets input{width:100%;}
.nd-targets .nd-tog{width:auto;}
.nd-stats{display:grid;grid-template-columns:repeat(auto-fill,minmax(220px,1fr));gap:12px;}
.nd-stat{background:var(--nd-surface-alt);border:1px solid var(--nd-border);border-radius:var(--nd-radius);padding:12px 14px;}
.nd-stat.bad{border-color:var(--nd-err);}
.nd-stat .nd-t{font-size:13px;font-weight:600;display:flex;justify-content:space-between;align-items:center;gap:6px;}
.nd-stat .nd-h{font-size:11px;color:var(--nd-muted);font-weight:400;}
.nd-stat .nd-m{display:flex;gap:14px;margin-top:9px;flex-wrap:wrap;}
.nd-metric{display:flex;flex-direction:column;}
.nd-metric .k{font-size:10px;color:var(--nd-muted);}
.nd-metric .v{font-size:16px;font-weight:600;font-variant-numeric:tabular-nums;}
.nd-metric .v.bad{color:var(--nd-err);}
.nd-metric .v.ok{color:var(--nd-ok);}
.nd-tag{font-size:10px;padding:2px 7px;border-radius:999px;background:var(--nd-ok);color:#fff;}
.nd-tag.bad{background:var(--nd-err);}
.nd-chartbox{position:relative;height:240px;background:var(--nd-surface-alt);border:1px solid var(--nd-border);border-radius:var(--nd-radius);overflow:hidden;}
#nd_chart{width:100%;height:100%;display:block;cursor:crosshair;}
.nd-tip{position:absolute;pointer-events:none;display:none;z-index:5;min-width:150px;max-width:260px;background:var(--nd-surface);border:1px solid var(--nd-accent-border);border-radius:6px;box-shadow:var(--nd-shadow);padding:8px 10px;font-size:11px;line-height:1.6;color:var(--nd-text);white-space:nowrap;}
.nd-tip .nd-tip-t{font-weight:600;color:var(--nd-accent);margin-bottom:4px;}
.nd-tip .nd-tip-r{display:flex;align-items:center;gap:6px;}
.nd-tip .nd-tip-r i{width:8px;height:8px;border-radius:2px;flex:none;}
.nd-tip .nd-tip-r b{margin-left:auto;font-variant-numeric:tabular-nums;}
.nd-tip .nd-tip-r span.nd-tip-name{overflow:hidden;text-overflow:ellipsis;max-width:120px;}
.nd-chart-scroll{display:flex;align-items:center;gap:6px;margin-top:8px;}
.nd-chart-scroll input[type=range]{flex:1;min-width:80px;accent-color:var(--nd-accent);cursor:pointer;}
.nd-scroll-cap{font-size:10px;color:var(--nd-muted);flex:none;}
.nd-scroll-label{font-size:11px;color:var(--nd-muted);white-space:nowrap;min-width:150px;text-align:right;}
.nd-chart-scroll input[type=range]:disabled{opacity:.4;cursor:default;}
.nd-legend{display:flex;gap:16px;font-size:11px;color:var(--nd-muted);margin-top:8px;flex-wrap:wrap;}
.nd-legend i{display:inline-block;width:10px;height:10px;border-radius:2px;margin-right:5px;vertical-align:middle;}
.nd-pre{background:var(--nd-input-bg);border:1px solid var(--nd-input-border);border-radius:5px;color:var(--nd-input-text);font-family:Consolas,Monaco,monospace;font-size:12px;line-height:1.55;padding:12px;max-height:300px;overflow:auto;white-space:pre-wrap;word-break:break-all;}
.nd-note{font-size:12px;color:var(--nd-muted);line-height:1.7;}
.nd-note b{color:var(--nd-text);}
.nd-hint{background:var(--nd-accent-soft);border:1px solid var(--nd-accent-border);border-radius:5px;padding:9px 12px;font-size:12px;line-height:1.6;margin-top:10px;}
.nd-hint.warn{background:rgba(240,173,78,.14);border-color:rgba(240,173,78,.5);}
.nd-tabs{display:flex;gap:6px;margin-bottom:12px;border-bottom:1px solid var(--nd-border);}
.nd-tab{font-size:13px;padding:7px 14px;cursor:pointer;color:var(--nd-muted);border-bottom:2px solid transparent;}
.nd-tab.active{color:var(--nd-accent);border-bottom-color:var(--nd-accent);font-weight:600;}
.nd-hidden{display:none!important;}
.nd-modal{position:fixed;inset:0;background:rgba(0,0,0,.5);display:flex;align-items:center;justify-content:center;z-index:9999;}
.nd-modal .nd-mbox{background:var(--nd-surface);border:1px solid var(--nd-border);border-radius:var(--nd-radius);width:min(720px,92vw);max-height:82vh;display:flex;flex-direction:column;box-shadow:0 10px 40px rgba(0,0,0,.4);}
.nd-modal .nd-mhd{padding:12px 16px;border-bottom:1px solid var(--nd-border);font-weight:600;display:flex;justify-content:space-between;}
.nd-modal .nd-mbd{padding:14px 16px;overflow:auto;}
.nd-modal textarea{width:100%;height:320px;background:var(--nd-input-bg);border:1px solid var(--nd-input-border);border-radius:5px;color:var(--nd-input-text);font-family:Consolas,monospace;font-size:12px;padding:10px;box-sizing:border-box;}
.nd-loading{color:var(--nd-muted);font-size:12px;}
</style>
</head>
<body>
<div id="nd_wrap">
  <div class="nd-card">
    <div class="nd-hd">
      <div>
        <div style="font-size:17px;font-weight:700;">
          <span class="nd-dot" id="nd_dot"></span>网络丢包诊断
          <span style="font-size:12px;font-weight:400;color:var(--nd-muted);">— 定位游戏突然掉 Ping</span>
        </div>
        <div style="font-size:12px;color:var(--nd-muted);margin-top:6px;" id="nd_status_text">正在读取状态…</div>
      </div>
      <div class="nd-badges">
        <span class="nd-badge" id="nd_ver_badge">插件 v1.0</span>
        <span class="nd-badge" id="nd_upd_badge">更新 -</span>
        <a class="nd-back" onclick="go_softcenter();" title="返回软件中心" style="display:inline-flex;align-items:center;">
          <img src="/images/backprev.png" alt="返回软件中心"
               onmouseover="this.src='/images/backprevclick.png'"
               onmouseout="this.src='/images/backprev.png'"
               style="width:24px;height:24px;cursor:pointer;">
        </a>
      </div>
    </div>
    <div class="nd-hint">
      <b>排查思路：</b>网关丢包→局域网/Wi-Fi；网关正常但公网丢包→光猫/运营商；仅游戏服务器丢包→游戏线路；MTR 某跳后开始丢包→定位运营商节点；丢包伴随带宽占满→需要 QoS 或限制下载。
    </div>
  </div>

  <div class="nd-card">
    <h2><span class="nd-bar"></span>监控目标</h2>
    <div class="nd-note" style="margin-bottom:10px;">每行一个目标，格式 <b>显示名称|IP或域名|1</b>（第三位 1=启用，0=停用）。可填游戏服务器 IP 精准排查。</div>
    <table class="nd-targets">
      <thead><tr><th style="width:35%;">名称</th><th style="width:50%;">IP / 域名</th><th style="width:15%;">启用</th></tr></thead>
      <tbody id="nd_target_rows"></tbody>
    </table>
    <div style="margin:10px 0;">
      <button class="nd-btn ghost sm" onclick="nd_add_row('', '', true);">+ 添加目标</button>
      <button class="nd-btn ghost sm" onclick="nd_preset_quick();">填入常用目标</button>
    </div>

    <div class="nd-row" style="margin-top:14px;">
      <div class="nd-field" style="max-width:130px;"><label>轮次间隔(秒)</label><input id="netdiag_interval" type="number" min="0" max="3600" value="0"/></div>
      <div class="nd-field" style="max-width:130px;"><label>每轮 Ping 次数</label><input id="netdiag_count" type="number" min="1" max="60" value="10"/></div>
      <div class="nd-field" style="max-width:130px;"><label>Ping 间隔(秒)</label><input id="netdiag_ping_interval" type="text" value="0.3"/></div>
      <div class="nd-field" style="max-width:130px;"><label>丢包告警(%)</label><input id="netdiag_loss_threshold" type="number" min="1" max="100" value="5"/></div>
      <div class="nd-field" style="max-width:140px;"><label>延迟告警(ms)</label><input id="netdiag_lat_threshold" type="number" min="1" value="150"/></div>
      <div class="nd-field" style="max-width:140px;"><label>抖动告警(ms)</label><input id="netdiag_jitter_threshold" type="number" min="1" value="30"/></div>
      <div class="nd-field" style="max-width:140px;"><label>带宽告警(%)</label><input id="netdiag_bw_warn" type="number" min="1" max="100" value="80"/></div>
      <div class="nd-field" style="max-width:140px;"><label>历史保留(条)</label><input id="netdiag_history_max" type="number" min="10" max="2000" value="120"/></div>
    </div>
    <div class="nd-row" style="margin-top:12px;align-items:center;">
      <label style="font-size:13px;display:flex;align-items:center;gap:6px;cursor:pointer;">
        <input id="netdiag_enable" type="checkbox" class="nd-tog" style="width:auto;"/> 启用持续监控（页面关闭后后台继续运行）
      </label>
      <button class="nd-btn" onclick="nd_apply();">保存并应用</button>
      <button class="nd-btn ghost" onclick="nd_stop();" id="nd_stop_btn">停止监控</button>
    </div>
  </div>

  <div class="nd-card">
    <h2><span class="nd-bar"></span>实时状态</h2>
    <div class="nd-stats" id="nd_stats"><div class="nd-loading">等待采样数据…（启用监控后约数秒出现）</div></div>
    <div id="nd_bw_hint" class="nd-hint nd-hidden"></div>
  </div>

  <div class="nd-card">
    <h2><span class="nd-bar"></span>历史趋势</h2>
    <div class="nd-tabs">
      <div class="nd-tab active" data-metric="loss" onclick="nd_switch_metric('loss');">丢包率</div>
      <div class="nd-tab" data-metric="a" onclick="nd_switch_metric('a');">平均延迟</div>
      <div class="nd-tab" data-metric="j" onclick="nd_switch_metric('j');">抖动</div>
    </div>
    <div class="nd-chartbox"><canvas id="nd_chart"></canvas><div class="nd-tip" id="nd_tip"></div></div>
    <div class="nd-chart-scroll">
      <span class="nd-scroll-cap">较早</span>
      <input type="range" id="nd_chart_scroll" min="0" max="0" value="0" oninput="ndOnScroll(this.value);" title="拖动查看更早的历史"/>
      <span class="nd-scroll-cap">最新</span>
      <span class="nd-scroll-label" id="nd_scroll_label"></span>
    </div>
    <div class="nd-legend" id="nd_legend"></div>
  </div>

  <div class="nd-card">
    <h2><span class="nd-bar"></span>路由追踪 (MTR)</h2>
    <div class="nd-row">
      <div class="nd-field"><label>目标 IP / 域名</label><input id="netdiag_trace_target" value="223.5.5.5"/></div>
      <div class="nd-field" style="max-width:150px;"><label>探测次数</label><input id="netdiag_trace_count" type="number" min="1" max="30" value="10"/></div>
      <button class="nd-btn" onclick="nd_trace();">开始追踪</button>
    </div>
    <div class="nd-note" style="margin:10px 0;">优先使用 mtr → traceroute → ping TTL 逐跳降级。追踪结果会显示在下方。</div>
    <div class="nd-pre" id="nd_trace_out">尚无追踪结果。点击「开始追踪」运行路由诊断。</div>
  </div>

  <div class="nd-card">
    <h2><span class="nd-bar"></span>事件日志与导出</h2>
    <div class="nd-row" style="margin-bottom:10px;">
      <button class="nd-btn ghost sm" onclick="nd_export();">导出 CSV 报告</button>
      <button class="nd-btn danger sm" onclick="nd_clear();">清空历史与事件</button>
    </div>
    <div class="nd-pre" id="nd_events">暂无事件记录。</div>
  </div>
</div>

<div class="nd-modal nd-hidden" id="nd_modal">
  <div class="nd-mbox">
    <div class="nd-mhd"><span id="nd_modal_title">日志</span><span onclick="nd_close_modal();" style="cursor:pointer;">✕</span></div>
    <div class="nd-mbd"><textarea id="nd_modal_area" readonly></textarea>
      <div id="nd_modal_dl" class="nd-hidden" style="margin-top:12px;">
        <a id="nd_modal_dl_link" href="/_temp/netdiag_report.csv" target="_blank" class="nd-btn" style="text-decoration:none;display:inline-block;">下载 CSV 报告</a>
      </div>
    </div>
  </div>
</div>

<script>
var db_nd = {};
var nd_status = null;
var nd_history = [];
var nd_events = [];
var nd_metric = 'loss';
var statusTimer = null;
var submitTimer = null;
var traceTimer = null;
var nd_colors = ['#4cb5ff','#22c55e','#f0ad4e','#ef4444','#a855f7','#14b8a6','#eab308','#ec4899'];
var nd_geom = null;   // 最近一次 renderChart 的绘图几何，供 tooltip 定位
var nd_hover = -1;    // 当前悬浮的数据点索引（全局索引）
var nd_view_off = 0;      // 窗口距最新数据的偏移点数；0=跟随最新（用偏移而非绝对索引，历史截断时窗口不漂移）
var nd_view_count = 40;   // 窗口显示的点数

function E(id){ return document.getElementById(id); }
function trim(s){ return (s||'').replace(/^\s+|\s+$/g,''); }
function esc(s){ var d=document.createElement('div'); d.textContent=(s==null?'':String(s)); return d.innerHTML; }
function go_softcenter(){
	// 与梅林原版插件一致：优先走软中心框架的返回函数，嵌入式下由父框架处理
	if(typeof reload_Soft_Center==='function'){ try{ reload_Soft_Center(); return; }catch(e){} }
	location.href='/Module_Softcenter.html';
}

function applyLightTheme(){
	var light=false;
	/* 嵌入式（小米/rogsoft 软件中心 iframe）背景为浅色，强制浅色主题，避免白底白字 */
	if(document.documentElement && /(^|\s)sc-embedded(\s|$)/.test(document.documentElement.className||'')){
		light=true;
	}
	try{
		if(!light){
			var body=getComputedStyle(document.body).backgroundColor;
			var m=body.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)/);
			if(m){ var lum=(parseInt(m[1])*299+parseInt(m[2])*587+parseInt(m[3])*114)/1000; light=lum>150; }
		}
	}catch(e){}
	E('nd_wrap').parentNode.classList.toggle('nd-ui-light', light);
}

/* ---------- 配置读取 ---------- */
function get_dbus(){
	$.ajax({
		type:'GET', url:'/_api/netdiag', dataType:'json', cache:false, async:false,
		success:function(data){
			db_nd=(data&&data.result&&data.result[0])?data.result[0]:{};
		}
	});
}
function splitTargets(s){
	var out=[];
	if(!s) return out;
	var parts=String(s).split(';;');
	for(var i=0;i<parts.length;i++){
		var p=parts[i].split('|');
		var name=trim(p[0]), host=trim(p[1]), en=(trim(p[2])==='0'?false:true);
		if(!name && !host) continue;
		out.push({name:name,host:host,en:en});
	}
	if(out.length===0) out.push({name:'网关',host:'gateway',en:true});
	return out;
}
function conf2obj(){
	var ids=['netdiag_interval','netdiag_count','netdiag_ping_interval','netdiag_loss_threshold',
		'netdiag_lat_threshold','netdiag_jitter_threshold','netdiag_bw_warn','netdiag_history_max',
		'netdiag_trace_target','netdiag_trace_count'];
	var defs={netdiag_interval:'0',netdiag_count:'10',netdiag_ping_interval:'0.3',netdiag_loss_threshold:'5',
		netdiag_lat_threshold:'150',netdiag_jitter_threshold:'30',netdiag_bw_warn:'80',netdiag_history_max:'120',
		netdiag_trace_target:'223.5.5.5',netdiag_trace_count:'10'};
	for(var i=0;i<ids.length;i++){
		var el=E(ids[i]); if(!el) continue;
		var v=db_nd[ids[i]];
		el.value=(typeof v!=='undefined'&&v!=='')?v:defs[ids[i]];
	}
	E('netdiag_enable').checked=(db_nd['netdiag_enable']=='1');
	var rows=splitTargets(db_nd['netdiag_targets']);
	E('nd_target_rows').innerHTML='';
	for(var j=0;j<rows.length;j++) nd_add_row(rows[j].name, rows[j].host, rows[j].en);
	if(db_nd['softcenter_module_netdiag_version']) E('nd_ver_badge').textContent='插件 v'+db_nd['softcenter_module_netdiag_version'];
}
function nd_add_row(name,host,en){
	var tr=document.createElement('tr');
	tr.innerHTML='<td><input type="text" class="nd_name" value="'+esc(name||'')+'" placeholder="如：游戏服务器"/></td>'+
		'<td><input type="text" class="nd_host" value="'+esc(host||'')+'" placeholder="IP 或域名，网关可填 gateway"/></td>'+
		'<td style="text-align:center;"><input type="checkbox" class="nd_en nd-tog" '+(en?'checked':'')+' style="width:auto;"/></td>';
	E('nd_target_rows').appendChild(tr);
}
function nd_preset_quick(){
	E('nd_target_rows').innerHTML='';
	nd_add_row('网关','gateway',true);
	nd_add_row('公网DNS-阿里','223.5.5.5',true);
	nd_add_row('公网DNS-腾讯','119.29.29.29',true);
}
function buildTargets(){
	var trs=E('nd_target_rows').getElementsByTagName('tr'), arr=[];
	for(var i=0;i<trs.length;i++){
		var name=trim(trs[i].getElementsByClassName('nd_name')[0].value);
		var host=trim(trs[i].getElementsByClassName('nd_host')[0].value);
		var en=trs[i].getElementsByClassName('nd_en')[0].checked?'1':'0';
		if(!host) continue;
		arr.push((name||host)+'|'+host+'|'+en);
	}
	return arr.join(';;');
}
function buildFields(){
	return {
		netdiag_targets: buildTargets(),
		netdiag_enable: E('netdiag_enable').checked?'1':'0',
		netdiag_interval: trim(E('netdiag_interval').value),
		netdiag_count: trim(E('netdiag_count').value),
		netdiag_ping_interval: trim(E('netdiag_ping_interval').value),
		netdiag_loss_threshold: trim(E('netdiag_loss_threshold').value),
		netdiag_lat_threshold: trim(E('netdiag_lat_threshold').value),
		netdiag_jitter_threshold: trim(E('netdiag_jitter_threshold').value),
		netdiag_bw_warn: trim(E('netdiag_bw_warn').value),
		netdiag_history_max: trim(E('netdiag_history_max').value),
		netdiag_trace_target: trim(E('netdiag_trace_target').value),
		netdiag_trace_count: trim(E('netdiag_trace_count').value)
	};
}

/* ---------- 应用 / 控制 ---------- */
function nd_apply(){
	if(!buildTargets()){ alert('请至少填写一个监控目标（IP 或域名）。'); return; }
	var cnt=parseInt(E('netdiag_count').value,10);
	if(isNaN(cnt)||cnt<1||cnt>60){ alert('每轮 Ping 次数请填写 1~60 之间的数字。'); return; }
	var uid=parseInt(Math.random()*100000000,10);
	var postData={id:uid,method:'netdiag_config.sh',params:[1],fields:buildFields()};
	openModal('应用配置日志', true);
	$.ajax({
		url:'/_api/', type:'POST', dataType:'json', cache:false, data:JSON.stringify(postData),
		success:function(res){
			if(res&&res.result==uid) pollSubmit();
			else setModalDone(false,'服务端返回异常，请重试。');
		},
		error:function(){ setModalDone(false,'提交请求失败，请检查路由器连接。'); }
	});
}
function pollSubmit(){
	$.ajax({
		url:'/_temp/netdiag_submit_log.txt', type:'GET', dataType:'text', cache:false,
		success:function(res){
			var ta=E('nd_modal_area');
			ta.value=cleanLog(res);
			ta.scrollTop=ta.scrollHeight;
			if(res&&res.indexOf('XU6J03M16')!==-1){
				var ok=res.indexOf('NETDIAG_RESULT=OK')!==-1;
				setModalDone(ok,'');
				setTimeout(function(){ refreshStatus(); },1000);
				return;
			}
			submitTimer=setTimeout(pollSubmit,500);
		},
		error:function(){ submitTimer=setTimeout(pollSubmit,700); }
	});
}
function cleanLog(s){
	if(!s) return '';
	return s.replace(/\r/g,'').replace(/^.*(NETDIAG_RESULT|XU6J03M16)=.*$/gm,'').replace(/\n{3,}/g,'\n\n').trim()+'\n';
}
function nd_stop(){
	if(!confirm('确定停止持续监控吗？后台采样与定时任务将一并停止。')) return;
	var uid=parseInt(Math.random()*100000000,10);
	var postData={id:uid,method:'netdiag_config.sh',params:[4],fields:{}};
	$.ajax({
		url:'/_api/', type:'POST', dataType:'json', cache:false, data:JSON.stringify(postData),
		success:function(){
			E('netdiag_enable').checked=false;
			alert('监控已停止。');
			refreshStatus();
		},
		error:function(){ alert('停止请求失败，请重试。'); }
	});
}
function nd_clear(){
	if(!confirm('确定清空历史曲线与事件日志吗？此操作不可恢复。')) return;
	var uid=parseInt(Math.random()*100000000,10);
	$.ajax({
		url:'/_api/', type:'POST', dataType:'json', cache:false,
		data:JSON.stringify({id:uid,method:'netdiag_config.sh',params:[2],fields:{}}),
		success:function(){ nd_history=[]; nd_events=[]; renderChart(); renderEvents(); alert('已清空。'); }
	});
}
function nd_export(){
	$.ajax({
		url:'/_api/', type:'POST', dataType:'json', cache:false,
		data:JSON.stringify({id:parseInt(Math.random()*1e8,10),method:'netdiag_config.sh',params:[3],fields:{}}),
		success:function(){
			openModal('CSV 报告已导出',true);
			E('nd_modal_area').value='报告已生成：netdiag_report.csv\n\n点击下方按钮在新标签中打开 / 下载。\n若浏览器直接显示文本，请右键另存为。';
			E('nd_modal_dl').classList.remove('nd-hidden');
			setModalDone(true,'');
		}
	});
}
function nd_trace(){
	var uid=parseInt(Math.random()*100000000,10);
	E('nd_trace_out').textContent='正在追踪，请稍候…';
	$.ajax({
		url:'/_api/', type:'POST', dataType:'json', cache:false,
		data:JSON.stringify({id:uid,method:'netdiag_trace.sh',params:[1],fields:{
			netdiag_trace_target:trim(E('netdiag_trace_target').value),
			netdiag_trace_count:trim(E('netdiag_trace_count').value)
		}}),
		success:function(res){ if(res&&res.result==uid) pollTrace(); },
		error:function(){ E('nd_trace_out').textContent='追踪请求失败。'; }
	});
}
function pollTrace(){
	$.ajax({
		url:'/_temp/netdiag_trace.txt', type:'GET', dataType:'text', cache:false,
		success:function(res){
			if(!res){ traceTimer=setTimeout(pollTrace,600); return; }
			E('nd_trace_out').textContent=cleanLog(res);
			if(res.indexOf('XU6J03M16')===-1) traceTimer=setTimeout(pollTrace,600);
		},
		error:function(){ traceTimer=setTimeout(pollTrace,900); }
	});
}

/* ---------- 状态 / 历史 / 事件 ---------- */
function loadStatusFiles(){
	$.ajax({
		type:'GET', url:'/_temp/netdiag_status.json', dataType:'json', cache:false,
		success:function(st){ nd_status=st; renderStatus(); },
		error:function(){ E('nd_status_text').textContent='状态文件暂不可用，请确认已启用监控。'; }
	});
	$.ajax({
		type:'GET', url:'/_temp/netdiag_history.json', dataType:'json', cache:false,
		success:function(h){ nd_history=Array.isArray(h)?h:[]; renderChart(); }
	});
	$.ajax({
		type:'GET', url:'/_temp/netdiag_events.json', dataType:'text', cache:false,
		success:function(t){ parseEvents(t); renderEvents(); }
	});
}
function refreshStatus(){
	// 先让 netdiag_status.sh 按真实 PID 校正状态文件，再读取，
	// 避免 GET 抢在 sed 校正之前拿到旧的 running:1（kill -9 后误报运行中）。
	$.ajax({
		type:'POST', cache:false, url:'/_api/', dataType:'json',
		data:JSON.stringify({id:parseInt(Math.random()*1e8,10),method:'netdiag_status.sh',params:[],fields:{}}),
		success:function(){ loadStatusFiles(); },
		error:function(){ loadStatusFiles(); }
	});
}
function parseEvents(text){
	var arr=[]; if(!text) { nd_events=arr; return; }
	var lines=text.split('\n');
	for(var i=0;i<lines.length;i++){
		var l=trim(lines[i]); if(!l||l.charAt(0)!=='{') continue;
		try{ arr.push(JSON.parse(l)); }catch(e){}
	}
	nd_events=arr.slice(-60).reverse();
}
function renderStatus(){
	if(!nd_status) return;
	var on=nd_status.running==1;
	E('nd_dot').className='nd-dot'+(on?' on':'');
	E('nd_status_text').textContent=on?('监控运行中 · PID '+nd_status.pid+' · 最近更新 '+nd_status.updated):'监控未运行 — 请在上方勾选「启用持续监控」并保存应用。';
	if(nd_status.updated && nd_status.updated!=='-') E('nd_upd_badge').textContent='更新 '+nd_status.updated;
	var latest=nd_status.latest||{};
	var targets=latest.targets||[];
	var box=E('nd_stats');
	if(!targets.length){ box.innerHTML='<div class="nd-loading">等待采样数据…（启用监控后约数秒出现）</div>'; }
	else{
		var html='';
		for(var i=0;i<targets.length;i++){
			var t=targets[i];
			var bad=t.bad==1;
			html+='<div class="nd-stat'+(bad?' bad':'')+'">'+
				'<div class="nd-t"><span>'+esc(t.n)+' <span class="nd-h">'+esc(t.h)+'</span></span><span class="nd-tag'+(bad?' bad':'')+'">'+(bad?'异常':'正常')+'</span></div>'+
				'<div class="nd-m">'+
					metricHtml('丢包率', t.l+'%', (parseFloat(t.l)>=parseInt(E('netdiag_loss_threshold').value||5)), false)+
					metricHtml('平均延迟', t.a+'ms', (parseFloat(t.a)>=parseInt(E('netdiag_lat_threshold').value||150)), true)+
					metricHtml('最大延迟', t.x+'ms', false, true)+
					metricHtml('抖动', t.j+'ms', (parseFloat(t.j)>=parseInt(E('netdiag_jitter_threshold').value||30)), true)+
				'</div></div>';
		}
		box.innerHTML=html;
	}
	var bw=latest.bw||{};
	var hint=E('nd_bw_hint');
	if(bw.warn==1){
		hint.className='nd-hint warn';
		hint.innerHTML='⚠ <b>带宽占用偏高</b>：'+esc(bw.if||'?')+' 当前接收 '+bw.rx+' KB/s、发送 '+bw.tx+' KB/s，链路占用约 '+bw.pct+'%。下载/上传占满带宽会造成游戏延迟突然飙升，建议限制下载速度或配置 QoS。';
	}else if(bw.pct>0){
		hint.className='nd-hint';
		hint.innerHTML='带宽：'+esc(bw.if||'?')+' 接收 '+bw.rx+' KB/s / 发送 '+bw.tx+' KB/s（占用约 '+bw.pct+'%）。';
	}else{
		hint.className='nd-hint nd-hidden';
	}
}
function metricHtml(k,v,bad,lowerBetter){
	var cls=bad?'v bad':'';
	return '<div class="nd-metric"><span class="k">'+k+'</span><span class="v '+cls+'">'+esc(v)+'</span></div>';
}
function renderEvents(){
	var box=E('nd_events');
	if(!nd_events.length){ box.textContent='暂无事件记录。'; return; }
	var s='';
	for(var i=0;i<nd_events.length;i++){
		var e=nd_events[i];
		s+='['+esc(e.time||'')+'] '+esc(e.name||'')+' ('+esc(e.host||'')+') — '+esc(e.reason||'')+'  丢包'+esc(e.loss)+'% 平均'+esc(e.avg)+'ms 抖动'+esc(e.jitter)+'ms\n';
	}
	box.textContent=s;
}

/* ---------- 趋势图 ---------- */
// 历史数据字段：l=丢包率 a=平均延迟 x=最大延迟 j=抖动；tab 的 'loss' 映射到 'l'
function metricField(){ return nd_metric==='loss'?'l':nd_metric; }
function nd_switch_metric(m){
	nd_metric=m;
	var tabs=document.querySelectorAll('.nd-tab');
	for(var i=0;i<tabs.length;i++) tabs[i].classList.toggle('active', tabs[i].getAttribute('data-metric')===m);
	renderChart();
}
function chartWindow(){
	var total=nd_history.length;
	var cnt=nd_view_count;
	if(cnt>total) cnt=total;
	var maxPos=total-cnt;
	var off=nd_view_off;
	if(off<0) off=0;
	if(off>maxPos) off=maxPos;
	if(total===0) return {start:0,count:0,data:[],off:0};
	var start=maxPos-off;
	return {start:start, count:cnt, data:nd_history.slice(start,start+cnt), off:off};
}
function updateScrollbar(win){
	var sc=E('nd_chart_scroll'), lb=E('nd_scroll_label'); if(!sc) return;
	var total=nd_history.length;
	var maxPos=total-win.count;
	sc.max=maxPos>0?maxPos:0;
	sc.value=maxPos-(win.off||0);   // 滑块最右=跟随最新
	sc.disabled=(maxPos<=0);
	if(lb){
		// 用时间段而非点序号，普通人能直接看懂当前窗口是哪一段时间的曲线
		if(!total){ lb.textContent=''; }
		else{
			var first=nd_history[win.start]||{};
			var last=nd_history[win.start+win.count-1]||{};
			var hm=function(t){ t=(t||''); return t.length>=19 ? t.slice(11) : t; };
			lb.textContent = hm(first.time)+' – '+hm(last.time) + (win.off===0 ? ' · 实时' : '');
		}
	}
}
function renderChart(){
	var cv=E('nd_chart'); if(!cv) return;
	initChartHover();  // 确保事件绑定（防御 ready 未执行或页面重载）
	var dpr=window.devicePixelRatio||1;
	var w=cv.clientWidth||600, h=cv.clientHeight||240;
	cv.width=w*dpr; cv.height=h*dpr;
	var g=cv.getContext('2d'); g.scale(dpr,dpr);
	g.clearRect(0,0,w,h);
	var pad={l:42,r:12,t:14,b:24};
	var cw=w-pad.l-pad.r, ch=h-pad.t-pad.b;
	var win=chartWindow();
	var view=win.data;
	nd_geom={w:w,h:h,pad:pad,cw:cw,ch:ch,n:view.length,start:win.start};
	updateScrollbar(win);
	// grid
	g.strokeStyle='rgba(128,128,128,.18)'; g.lineWidth=1;
	for(var i=0;i<=4;i++){
		var y=pad.t+ch*i/4;
		g.beginPath(); g.moveTo(pad.l,y); g.lineTo(w-pad.r,y); g.stroke();
	}
	g.fillStyle='rgba(150,150,150,.9)'; g.font='10px sans-serif'; g.textAlign='right';
	for(var j=0;j<=4;j++){
		var val=ndAxisMax(view)*(4-j)/4;
		g.fillText(val.toFixed(0)+(nd_metric==='loss'?'%':''), pad.l-6, pad.t+ch*j/4+3);
	}
	if(!view.length){
		g.fillStyle='rgba(150,150,150,.9)'; g.textAlign='center'; g.font='12px sans-serif';
		g.fillText('暂无历史数据', w/2, h/2); E('nd_legend').innerHTML='';
		var tipEl=E('nd_tip'); if(tipEl) tipEl.style.display='none';
		return;
	}
	// series: one line per target
	var names=[];
	for(var t=0;t<view[0].targets.length;t++) names.push(view[0].targets[t].n);
	var legend='';
	for(var s=0;s<names.length;s++){
		var color=nd_colors[s%nd_colors.length];
		legend+='<span><i style="background:'+color+'"></i>'+esc(names[s])+'</span>';
		drawSeries(g, s, color, names.length, view, metricField(), pad, cw, ch);
	}
	E('nd_legend').innerHTML=legend;
	// hover 竖线与圆点（在折线之上绘制）
	if(nd_hover>=win.start && nd_hover<win.start+view.length){
		var local=nd_hover-win.start;
		var hx=pad.l+(view.length===1?cw/2:cw*local/(view.length-1));
		g.strokeStyle='rgba(128,128,128,.55)'; g.lineWidth=1; g.setLineDash([3,3]);
		g.beginPath(); g.moveTo(hx,pad.t); g.lineTo(hx,pad.t+ch); g.stroke(); g.setLineDash([]);
		var ax=ndAxisMax(view);
		var hts=view[local].targets||[];
		for(var k=0;k<hts.length;k++){
			var v=parseFloat(hts[k][metricField()]); if(isNaN(v)) v=0; if(v>ax) v=ax;
			var hy=pad.t+ch-(v/ax)*ch;
			g.fillStyle=nd_colors[k%nd_colors.length];
			g.beginPath(); g.arc(hx,hy,3.5,0,Math.PI*2); g.fill();
			g.strokeStyle='rgba(255,255,255,.75)'; g.lineWidth=1; g.stroke();
		}
	}
}
function metricLabel(){ return nd_metric==='loss'?'丢包率':(nd_metric==='a'?'平均延迟':'抖动'); }
function metricUnit(){ return nd_metric==='loss'?'%':'ms'; }
function fmtMetric(v){ v=parseFloat(v)||0; return v.toFixed(1)+metricUnit(); }
function showTip(idx, clientX){
	var tip=E('nd_tip'), cv=E('nd_chart'); if(!tip||!cv||!nd_geom) return;
	var h=nd_history[idx]; if(!h) return;  // idx 为全局索引
	var r=cv.getBoundingClientRect();
	var html='<div class="nd-tip-t">'+esc(h.time||'')+' · '+metricLabel()+'</div>';
	var ts=h.targets||[];
	for(var i=0;i<ts.length;i++){
		html+='<div class="nd-tip-r"><i style="background:'+nd_colors[i%nd_colors.length]+'"></i>'+
			'<span class="nd-tip-name">'+esc(ts[i].n||ts[i].h||'')+'</span><b>'+fmtMetric(ts[i][metricField()])+'</b></div>';
	}
	tip.innerHTML=html;
	tip.style.display='block';
	// 定位：跟随鼠标，靠近右边缘时翻转到左侧
	var x=clientX-r.left, y=nd_geom.pad.t+30;
	var tw=tip.offsetWidth||160;
	if(x+14+tw>r.width) x=x-tw-14; else x=x+14;
	if(x<0) x=0;
	tip.style.left=x+'px';
	tip.style.top=y+'px';
}
function hideTip(){
	var tip=E('nd_tip'); if(tip) tip.style.display='none';
	nd_hover=-1;
	// 重绘以清除竖线
	if(nd_geom) renderChart();
}
function ndOnScroll(v){
	var win=chartWindow();
	var total=nd_history.length;
	var maxPos=total-win.count;
	var start=parseInt(v,10)||0;
	// 滑块值是窗口起点；拖到最右端即恢复跟随最新（off=0）
	var off=maxPos-start;
	if(off<0) off=0; if(off>maxPos) off=maxPos;
	nd_view_off=off;
	renderChart();
}
function initChartHover(){
	var cv=E('nd_chart'); if(!cv||cv._hoverBound) return;
	cv._hoverBound=true;
	cv.addEventListener('mousemove',function(e){
		if(!nd_geom||!nd_geom.n){ return; }
		var r=cv.getBoundingClientRect();
		var x=e.clientX-r.left, p=nd_geom.pad, cw=nd_geom.cw;
		if(x<p.l-6||x>p.l+cw+6){ if(nd_hover!==-1){ nd_hover=-1; renderChart(); } hideTip(); return; }
		var local=nd_geom.n===1?0:Math.round((x-p.l)/cw*(nd_geom.n-1));
		if(local<0) local=0; if(local>=nd_geom.n) local=nd_geom.n-1;
		var idx=nd_geom.start+local;  // 全局索引
		if(idx!==nd_hover){ nd_hover=idx; renderChart(); }
		showTip(idx,e.clientX);
	});
	cv.addEventListener('mouseleave',function(){ hideTip(); });
	// 滚轮平移时间窗口
	cv.addEventListener('wheel',function(e){
		var total=nd_history.length, cnt=Math.min(nd_view_count,total||nd_view_count);
		if(total<=cnt) return;
		e.preventDefault();
		var win=chartWindow();
		var step=Math.max(1,Math.ceil(cnt/5));
		var off=win.off+(e.deltaY>0?step:-step);
		var maxPos=total-cnt;
		if(off<0) off=0; if(off>maxPos) off=maxPos;
		nd_view_off=off;
		renderChart();
	},{passive:false});
}
function ndAxisMax(view){
	if(nd_metric==='loss') return 100;
	var mx=1;
	var arr=view||chartWindow().data;
	for(var i=0;i<arr.length;i++){
		var ts=arr[i].targets||[];
		for(var j=0;j<ts.length;j++){
			var v=parseFloat(ts[j][metricField()])||0; if(v>mx) mx=v;
		}
	}
	return Math.ceil(mx*1.2);
}
function drawSeries(g, idx, color, total, hist, metric, pad, cw, ch){
	var ax=ndAxisMax();
	g.strokeStyle=color; g.lineWidth=1.8; g.beginPath();
	var started=false;
	for(var i=0;i<hist.length;i++){
		var ts=hist[i].targets||[]; if(idx>=ts.length) continue;
		var v=parseFloat(ts[idx][metric]); if(isNaN(v)) v=0; if(v>ax) v=ax;
		var x=pad.l+(hist.length===1?cw/2:cw*i/(hist.length-1));
		var y=pad.t+ch-(v/ax)*ch;
		if(!started){ g.moveTo(x,y); started=true; } else g.lineTo(x,y);
	}
	g.stroke();
}

/* ---------- 模态框 ---------- */
function openModal(title, running){
	E('nd_modal_title').textContent=title;
	E('nd_modal_area').value=running?'正在执行，请稍候…':'';
	E('nd_modal_dl').classList.add('nd-hidden');
	E('nd_modal').classList.remove('nd-hidden');
}
function setModalDone(ok, msg){
	E('nd_modal_title').textContent=(ok?'完成：':'失败：')+E('nd_modal_title').textContent.replace(/^(完成|失败)：/,'');
	if(msg) E('nd_modal_area').value=msg;
}
function nd_close_modal(){
	if(submitTimer){ clearTimeout(submitTimer); submitTimer=null; }
	E('nd_modal').classList.add('nd-hidden');
}

$(function(){
	applyLightTheme();
	setTimeout(applyLightTheme, 80);
	setTimeout(applyLightTheme, 400);
	get_dbus();
	conf2obj();
	initChartHover();
	refreshStatus();
	statusTimer=setInterval(refreshStatus,10000);
});
</script>
</body>
</html>
