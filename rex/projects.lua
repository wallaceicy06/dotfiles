-- Projects: one Rex session per project, run by a coordinator Claude session.
-- Loaded from init.lua on both machines. Rex for Mac runs these actions on the
-- Mac, so they must not assume they run on the devbox: they reach it only
-- through the focused session's terminal and server API. Run them with a
-- devbox session focused.

-- Resume belongs to the server that restores the session: the devbox.
if (os.getenv("HOME") or ""):match("^/home/") then
  rex.set("resume.trust.claude.dir", "~")
end

-- One Rex session per project. Its first tab runs the coordinator, a Claude
-- session that follows the `coordinate` skill and opens workers in more tabs
-- (see ~/.claude/skills/coordinate and ~/.local/bin/rex-worker on the devbox).
-- Each project is a dirt worktree at ~/projects/<name>, detached on
-- origin/main, holding sandbox/sharger/<name>/PLAN.md. Claude trusts worktrees
-- of a trusted repo, so a new project doesn't stop at a trust prompt.
local PROJECTS = "~/projects"
local SHELL = "com.superlogical.terminal.shell"
local TERMINAL = "com.superlogical.terminal"

local function devbox_home(ctx)
  local r, err = rex.block.call(TERMINAL, "list_dir", { block_id = ctx.block_id, path = "~" })
  if r == nil or r.home == nil or not r.home:match("^/home/") then
    error("Focus a devbox terminal first", 0)
  end
  return r.home
end

local function find_session(label)
  local r, err = rex.call("session.list", {})
  if r == nil then error(err, 0) end
  for _, s in ipairs(r.sessions or {}) do
    if s.label == label then return s.session_id end
  end
  return nil
end

local function shell_quote(s)
  return "'" .. s:gsub("'", "'\\''") .. "'"
end

-- Coordinators are navy (builders green, reviewer purple: see rex-worker). The
-- shell sets the background with OSC 11, because Rex for Mac replaces a theme
-- set through the server's set_theme with its own.
--
-- Claude is typed into an interactive shell rather than run as the block's
-- command: it then loads the zsh PATH, leaves a shell behind when it exits,
-- and stays eligible for resume (Rex only resumes programs under a shell).
local function start_project(home, name)
  local dir = (PROJECTS:gsub("^~", home)) .. "/" .. name
  local q = shell_quote(dir)
  local input = string.format(
    "printf '\\033]11;#0b1d33\\007'; { [ -d %s ] || { git -C ~/dirt fetch origin main && git -C ~/dirt worktree add --detach %s origin/main; }; } && cd %s && claude -n %s %s\r",
    q, q, q, shell_quote(name), shell_quote("/coordinate " .. name))
  local r, err = rex.call("session.create", {
    label = name,
    initial_windows = {
      {
        window_label = "coordinator",
        layout = rex.layout.block{ flavor = SHELL, options = { cwd = home, initial_input = input } },
      },
    },
  })
  if r == nil then error(err, 0) end
  return r.session_id
end

local function open_project(home, name)
  local id = find_session(name) or start_project(home, name)
  rex.client.queue("session.select", { session_id = id })
  return { session_id = id }
end

rex.action{
  name = "open_project",
  title = "Open Project…",
  description = "Switch to a project's Rex session, or start its coordinator.",
  category = "Projects",
  keywords = "claude coordinator stack worktree",
  run = function(ctx, args)
    local home = devbox_home(ctx)
    local r = rex.block.call(TERMINAL, "list_dir", { block_id = ctx.block_id, path = PROJECTS })
    local names = {}
    for _, e in ipairs((r and r.entries) or {}) do
      if not e.name:match("^%.") then names[#names + 1] = e.name end
    end
    table.sort(names)
    local items = {}
    for _, n in ipairs(names) do
      items[#items + 1] = {
        id = n,
        title = n,
        icon = "folder",
        detail = find_session(n) and "open" or nil,
      }
    end
    local name = rex.ui.pick{ title = "Open project", placeholder = "Filter projects", items = items }
    if name == nil then return end
    return open_project(home, name)
  end,
}

rex.action{
  name = "new_project",
  title = "New Project…",
  description = "Create a project and start its coordinator in a new Rex session.",
  category = "Projects",
  keywords = "claude coordinator stack worktree",
  run = function(ctx, args)
    local home = devbox_home(ctx)
    local name = rex.ui.input{
      title = "New project",
      placeholder = "fleet-id-migration",
      confirm = "Start coordinator",
    }
    if name == nil or name == "" then return end
    if not name:match("^[%w%._%-]+$") then
      error("Project names may use letters, digits, '.', '_' and '-'", 0)
    end
    return open_project(home, name)
  end,
}

rex.bind("shift+cmd+o", "open_project")
rex.bind("shift+cmd+n", "new_project")
