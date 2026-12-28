-- Rex config, shared by every machine: ~/.config/rex links here.
-- Rex for Mac runs actions and key bindings from the Mac's own config, never
-- from the remote host's, so both machines load this same file.

-- cmd+k clears the terminal; the session picker moves to shift+cmd+k
rex.bind("cmd+k", "com.superlogical.terminal.clear")
rex.bind("shift+cmd+k", "session.switch")

-- tmux (prefix ctrl+a)
rex.bind("ctrl+a>ctrl+a", "pane.send_key", { key = "ctrl+a" })
rex.bind("ctrl+a>shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+a>-", "pane.split", { direction = "down" })
rex.bind("alt+left", "pane.focus", { direction = "left" })
rex.bind("alt+right", "pane.focus", { direction = "right" })
rex.bind("alt+up", "pane.focus", { direction = "up" })
rex.bind("alt+down", "pane.focus", { direction = "down" })

local HOME = os.getenv("HOME") or ""
local REX_DIR = HOME .. "/.config/rex"

local function run(argv, opts)
  local r, err = rex.exec(argv, opts)
  if r == nil then error(err, 0) end
  if not r.ok then error(r.stderr, 0) end
  return r.stdout
end

-- Restart Claude Code with `claude --resume` when a Linux server restores a
-- session, such as after a remote workspace stops and comes back.
if HOME:match("^/home/") then
  rex.set("resume.trust.claude.dir", "~")
end

-- git follows the ~/.config/rex link into the dotfiles checkout, wherever it
-- was cloned. A copy synced from the devbox is uncommitted, so it is dropped
-- first: the pull brings whatever of it was merged.
rex.action{
  name = "pull_dotfiles",
  title = "Pull Dotfiles",
  description = "Fast-forward the dotfiles checkout, then reload this config.",
  category = "Dotfiles",
  run = function(ctx, args)
    run({ "git", "checkout", "--", "." }, { cwd = REX_DIR, timeout = 10 })
    local out = run({ "git", "pull", "--ff-only" }, { cwd = REX_DIR, timeout = 30 })
    rex.client.queue("client.config.reload")
    return { output = out }
  end,
}

-- For trying a change before it is committed: copies the devbox's live Rex
-- config over this machine's copy. The ssh name is kept outside the dotfiles,
-- because it differs per machine.
local DEVBOX_FILE = HOME .. "/.config/rex-devbox"

rex.action{
  name = "sync_rex_from_devbox",
  title = "Sync Rex Config from Devbox",
  description = "Copy the devbox's uncommitted Rex config here and reload. Pull Dotfiles undoes it.",
  category = "Dotfiles",
  run = function(ctx, args)
    if HOME:match("^/home/") then error("Run this from the Mac", 0) end
    local host
    local f = io.open(DEVBOX_FILE, "r")
    if f then host = (f:read("*l") or ""):match("^%s*(%S+)"); f:close() end
    if host == nil then
      host = rex.ui.input{ title = "Devbox ssh host", placeholder = "the name you pass to ssh" }
      if host == nil or host == "" then return end
      f = assert(io.open(DEVBOX_FILE, "w")); f:write(host, "\n"); f:close()
    end
    run({ "scp", "-q", host .. ":.config/rex/*.lua", REX_DIR .. "/" }, { timeout = 30 })
    rex.client.queue("client.config.reload")
    return { host = host }
  end,
}

-- A fork of these dotfiles adds its own config in rex/local.lua, next to
-- this file.
local here = debug.getinfo(1, "S").source:match("^@?(.*/)") or (REX_DIR .. "/")
local f = io.open(here .. "local.lua", "r")
if f then
  f:close()
  require("local")
end
