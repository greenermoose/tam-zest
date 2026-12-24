
-- Browser trial: report windows to the page, which waits for the terminal.
local function report(ev) tp.spawn{"/run/kw/bin/demo-window", ev.event, ev.title} end
tp.on("window.open", report)
tp.on("window.change", report)
