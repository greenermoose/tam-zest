local function terminal() tp.spawn{"tam-last"} end
local function browser() tp.spawn{"tam-zest", "browser"} end
tp.on("startup", function()
    tp.spawn{"tam-dock", "--menu-control"}
    tp.spawn{"tam-last", "-e", "tam-zest", "tour"}
end)
tp.on("monitor.remove", function() tp.dsp.quit()() end)
for _, mod in ipairs({"Alt+", "Meta+"}) do
    tp.bind(mod .. "Return", terminal)
    tp.bind(mod .. "b", browser)
    tp.bind(mod .. "j", tp.dsp.focus("next"))
    tp.bind(mod .. "w", tp.dsp.close())
    tp.bind(mod .. "Shift+e", tp.dsp.quit())
    tp.bind(mod .. "Space", function() tp.spawn{"tam-dock", "menu", "toggle"} end)
    for i = 1, 9 do tp.bind(mod .. i, tp.dsp.tag("view", i)) end
end
