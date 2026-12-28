-- Rex config, shared by the Mac and the devbox: ~/.config/rex links here.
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

-- git follows the ~/.config/rex link into the dotfiles checkout, wherever it
-- was cloned.
rex.action{
  name = "pull_dotfiles",
  title = "Pull Dotfiles",
  description = "Fast-forward the dotfiles checkout, then reload this config.",
  category = "Dotfiles",
  run = function(ctx, args)
    local r, err = rex.exec({ "git", "pull", "--ff-only" },
      { cwd = os.getenv("HOME") .. "/.config/rex", timeout = 30 })
    if r == nil then error(err, 0) end
    if not r.ok then error(r.stderr, 0) end
    rex.client.queue("client.config.reload")
    return { output = r.stdout }
  end,
}

require("projects")
