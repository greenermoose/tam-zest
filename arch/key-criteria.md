# Key criteria

Fred, 2026-12-23: "We do not want to make it too easy for people to try
Tamlinux." Someone who codes on a Windows or Mac computer should need
`git clone`, `make` and a web browser. This replaced the 2026-12-16 goal of
being as easy as possible.

The numbers are working targets. Measure each one and record the result in
[the plan](../plans/P05-browser-demo.md).

1. **Few tools.** Say which ones up front, with how to get them. Never ask
   for a virtual machine, WSL, Python or a container tool.
2. **Quick to start.** At 50 Mbit/s, the desktop is ready within 60 seconds
   and needs less than 150 MB before Chromium.
3. **Works on an ordinary computer** with 8 GB of memory and integrated
   graphics.
4. **The real desktop.** Readable text and a working keyboard and pointer.
   Keep Chromium, so that people can try real work.
5. **Everything has a control to click,** because browsers keep many Meta
   shortcuts for themselves.
6. **Safe.** Installs nothing, shares no folders and answers only this
   computer. Chromium's page processes stay sandboxed.
7. **Easy to leave.** Closing the tab ends it. Deleting the folder removes it.
8. **Failures explain themselves** in plain words, with the next thing to do.
