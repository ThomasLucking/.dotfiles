-- Rex config migrated from zellij (~/.config/zellij/config.kdl), kitty (~/.config/kitty/kitty.conf)
-- and Herdr (~/.config/herdr/config.toml; nothing to bind there).
-- zellij used clear-defaults=true: only its file's bindings are migrated.

------------------------------------------------------------------------
-- Helper: run an action, then return to normal (no mode active)
------------------------------------------------------------------------
rex.action{
  name  = "then_normal",
  title = "Run an action and return to normal mode",
  args  = { action = "string", args = "object?" },
  run   = function(ctx, args)
    rex.client.queue(args.action, args.args or {})
    rex.client.queue("client.mode.exit_all")
  end,
}

------------------------------------------------------------------------
-- zellij modes
------------------------------------------------------------------------
-- locked passes keys through to programs, so it is not exclusive.
for _, m in ipairs({ "pane", "tab", "resize", "move", "scroll", "session", "tmux" }) do
  rex.mode(m, { exclusive = true })
end

-- Prefix for a mode ("" = normal, i.e. no Rex mode)
local function k(mode, key) return mode == "" and key or (mode .. "/" .. key) end

-- shared_except "locked" (config.kdl:155-168): normal + every Rex mode
local not_locked = { "", "pane", "tab", "resize", "move", "scroll", "session", "tmux" }
for _, m in ipairs(not_locked) do
  rex.bind(k(m, "ctrl+g"), "client.mode.enter", { name = "locked" })              -- :162
  rex.bind(k(m, "alt+i"), "client.tab.move", { direction = "backward" })          -- :163
  rex.bind(k(m, "alt+n"), "pane.split", { direction = "auto" })                   -- :164
  rex.bind(k(m, "alt+o"), "client.tab.move", { direction = "forward" })           -- :165
end

-- shared_except mode-entry keys (config.kdl:170-199)
local entries = {
  { key = "ctrl+h", mode = "move" },     -- :171
  { key = "ctrl+o", mode = "session" },  -- :174
  { key = "ctrl+b", mode = "tmux",   skip = { scroll = true, tmux = true } },  -- :187
  { key = "ctrl+s", mode = "scroll", skip = { scroll = true } },               -- :190
  { key = "ctrl+t", mode = "tab" },      -- :193
  { key = "ctrl+p", mode = "pane" },     -- :196
  { key = "ctrl+n", mode = "resize" },   -- :199
}
for _, e in ipairs(entries) do
  for _, m in ipairs(not_locked) do
    if m ~= e.mode and not (e.skip and e.skip[m]) then
      rex.bind(k(m, e.key), "client.mode.enter", { name = e.mode })
    end
  end
end

-- shared_except "locked" "scroll" (config.kdl:176-185): focus with alt
local alt_focus = {
  ["alt+left"] = "left", ["alt+down"] = "down", ["alt+up"] = "up", ["alt+right"] = "right",
  ["alt+h"] = "left", ["alt+j"] = "down", ["alt+k"] = "up", ["alt+l"] = "right",
}
for _, m in ipairs(not_locked) do
  if m ~= "scroll" then
    for key, dir in pairs(alt_focus) do
      rex.bind(k(m, key), "pane.focus", { direction = dir })
    end
  end
end

-- enter / esc return to normal (config.kdl:202, :205)
for _, m in ipairs({ "pane", "tab", "resize", "move", "scroll", "session", "tmux" }) do
  rex.bind(m .. "/enter", "client.mode.exit_all")
  rex.bind(m .. "/esc", "client.mode.exit_all")
end

-- locked (config.kdl:7)
rex.bind("locked/ctrl+g", "client.mode.exit_all")


rex.bind("cmd+left", "pane.move", {direction = "left"})
rex.bind("cmd+right", "pane.move", {direction = "right"})
rex.bind("cmd+shift+f", "pane.zoom")

-- pane (config.kdl:9-29, :208)
rex.bind("pane/left",  "pane.focus", { direction = "left" })
rex.bind("pane/down",  "pane.focus", { direction = "down" })
rex.bind("pane/up",    "pane.focus", { direction = "up" })
rex.bind("pane/right", "pane.focus", { direction = "right" })
rex.bind("pane/h",     "pane.focus", { direction = "left" })
rex.bind("pane/j",     "pane.focus", { direction = "down" })
rex.bind("pane/k",     "pane.focus", { direction = "up" })
rex.bind("pane/l",     "pane.focus", { direction = "right" })
rex.bind("pane/c", "then_normal", { action = "pane.rename" })
rex.bind("pane/d", "then_normal", { action = "pane.split", args = { direction = "down" } })
rex.bind("pane/f", "then_normal", { action = "pane.zoom" })
rex.bind("pane/n", "then_normal", { action = "pane.split", args = { direction = "auto" } })
rex.bind("pane/p", "pane.focus_next")
rex.bind("pane/ctrl+p", "client.mode.exit_all")
rex.bind("pane/r", "then_normal", { action = "pane.split", args = { direction = "right" } })
rex.bind("pane/x", "then_normal", { action = "pane.close" })

-- tab (config.kdl:31-57)
rex.bind("tab/left",  "client.tab.previous")
rex.bind("tab/down",  "client.tab.next")
rex.bind("tab/up",    "client.tab.previous")
rex.bind("tab/right", "client.tab.next")
for i = 1, 9 do
  rex.bind("tab/" .. i, "then_normal", { action = "client.tab.goto", args = { index = i } })
end
rex.bind("tab/b", "then_normal", { action = "pane.move_to_new_tab" })
rex.bind("tab/h", "client.tab.previous")
rex.bind("tab/j", "client.tab.next")
rex.bind("tab/k", "client.tab.previous")
rex.bind("tab/l", "client.tab.next")
rex.bind("tab/n", "then_normal", { action = "client.tab.new" })
rex.bind("tab/r", "then_normal", { action = "client.tab.rename" })
rex.bind("tab/ctrl+t", "client.mode.exit_all")
rex.bind("tab/x", "then_normal", { action = "client.tab.close" })

-- resize (config.kdl:59-75)
rex.bind("resize/left",  "pane.resize", { direction = "left" })
rex.bind("resize/down",  "pane.resize", { direction = "down" })
rex.bind("resize/up",    "pane.resize", { direction = "up" })
rex.bind("resize/right", "pane.resize", { direction = "right" })
rex.bind("resize/h",     "pane.resize", { direction = "left" })
rex.bind("resize/j",     "pane.resize", { direction = "down" })
rex.bind("resize/k",     "pane.resize", { direction = "up" })
rex.bind("resize/l",     "pane.resize", { direction = "right" })
rex.bind("resize/ctrl+n", "client.mode.exit_all")
-- scroll (config.kdl:91-100, :225)
for key, dir in pairs(alt_focus) do
  rex.bind("scroll/" .. key, "then_normal", { action = "pane.focus", args = { direction = dir } })
end
rex.bind("scroll/ctrl+s", "client.mode.exit_all")

-- session (config.kdl:132)
rex.bind("session/ctrl+o", "client.mode.exit_all")

-- tmux (config.kdl:208, :246-264)
rex.bind("tmux/x",     "then_normal", { action = "pane.close" })
rex.bind("tmux/left",  "then_normal", { action = "pane.focus", args = { direction = "left" } })
rex.bind("tmux/down",  "then_normal", { action = "pane.focus", args = { direction = "down" } })
rex.bind("tmux/up",    "then_normal", { action = "pane.focus", args = { direction = "up" } })
rex.bind("tmux/right", "then_normal", { action = "pane.focus", args = { direction = "right" } })
rex.bind("tmux/shift+'", "then_normal", { action = "pane.split", args = { direction = "down" } })
rex.bind("tmux/shift+5", "then_normal", { action = "pane.split", args = { direction = "right" } })
rex.bind("tmux/,",     "then_normal", { action = "client.tab.rename" })
rex.bind("tmux/[",     "client.mode.enter", { name = "scroll" })
rex.bind("tmux/ctrl+b", "then_normal", { action = "pane.send_key", args = { key = "ctrl+b" } })
rex.bind("tmux/c",     "then_normal", { action = "client.tab.new" })
rex.bind("tmux/h",     "then_normal", { action = "pane.focus", args = { direction = "left" } })
rex.bind("tmux/j",     "then_normal", { action = "pane.focus", args = { direction = "down" } })
rex.bind("tmux/k",     "then_normal", { action = "pane.focus", args = { direction = "up" } })
rex.bind("tmux/l",     "then_normal", { action = "pane.focus", args = { direction = "right" } })
rex.bind("tmux/n",     "then_normal", { action = "client.tab.next" })
rex.bind("tmux/o",     "pane.focus_next")
rex.bind("tmux/p",     "then_normal", { action = "client.tab.previous" })
rex.bind("tmux/z",     "then_normal", { action = "pane.zoom" })

------------------------------------------------------------------------
-- kitty (kitty_mod = ctrl+shift)
------------------------------------------------------------------------
rex.bind("ctrl+shift+enter", "pane.split", { direction = "auto" })   -- kitty.conf:45
rex.bind("ctrl+shift+t", "client.tab.new")                           -- kitty.conf:46
rex.bind("ctrl+shift+n", "client.window.new")                        -- kitty.conf:47
rex.bind("shift+cmd+enter", "pane.split", { direction = "right" })   -- kitty.conf:132
