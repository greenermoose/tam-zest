local function terminal() tp.spawn{"tam-last"} end
local function browser() tp.spawn{"tam-zest", "browser"} end
tp.on("startup", function()
    tp.spawn{"tam-dock", "--menu-control"}
    tp.spawn{"tam-last", "-e", "tam-zest", "tour"}
end)
tp.on("monitor.remove", function() tp.dsp.quit()() end)
tp.bind("Meta+Return", terminal)
tp.bind("Meta+b", browser)
tp.bind("Meta+j", tp.dsp.focus("next"))
tp.bind("Meta+w", tp.dsp.close())
tp.bind("Meta+Shift+e", tp.dsp.quit())
tp.bind("Meta+Space", function() tp.spawn{"tam-dock", "menu", "toggle"} end)
for i = 1, 9 do tp.bind("Meta+" .. i, tp.dsp.tag("view", i)) end
