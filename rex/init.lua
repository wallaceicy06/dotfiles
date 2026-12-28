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
-- was cloned.
rex.action{
  name = "pull_dotfiles",
  title = "Pull Dotfiles",
  description = "Fast-forward the dotfiles checkout, then reload this config.",
  category = "Dotfiles",
  run = function(ctx, args)
    local out = run({ "git", "pull", "--ff-only" }, { cwd = REX_DIR, timeout = 30 })
    rex.client.queue("client.config.reload")
    return { output = out }
  end,
}

-- Work machines add their own config in rex/work.lua, next to this file.
local here = debug.getinfo(1, "S").source:match("^@?(.*/)") or (REX_DIR .. "/")
local f = io.open(here .. "work.lua", "r")
if f then
  f:close()
  require("work")
end
