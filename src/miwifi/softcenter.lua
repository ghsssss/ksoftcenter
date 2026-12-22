module("luci.controller.web.softcenter", package.seeall)

function index()
    entry({"web", "softcenter"}, call("action_softcenter"), nil).leaf = true
    entry({"web", "softcenter", "offline"}, call("action_offline"), nil).leaf = true
end

function action_softcenter()
    luci.template.render("web/softcenter", { sc_page = "Module_Softcenter.html", sc_tab = "softcenter" })
end

function action_offline()
    luci.template.render("web/softcenter", { sc_page = "Module_Softsetting.html", sc_tab = "offline" })
end
