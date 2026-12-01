# Working in these dotfiles

`~/dotfiles` is the **live config**: `~/.config/hypr`, `~/.config/omarchy`, ...
are links into it (GNU Stow), so every saved file here changes the desktop
the user is working in right now.  Hyprland reloads on save.  Several Claude
sessions may be working here at the same time.

<If Omarchy:> Omarchy's defaults are in `/usr/share/omarchy` (`$OMARCHY_PATH`);
they belong to Omarchy and change with system updates.  Never edit them.
Change things in this repo: `hypr/.config/hypr/` (`hyprland.lua` loads
Omarchy's defaults, then `monitors.lua`, `input.lua`, `bindings.lua`,
`looknfeel.lua`, `autostart.lua`; use `o.bind` / `o.rebind` for keybinds) and
`omarchy/.config/omarchy/` (`shell.json`, `shell.toml`, plugins).  Generated
state (theme, monitor panel) is in `~/.local/state/omarchy`, not here.

## Rules

1. **Never edit in `~/dotfiles` directly.**  It stays on `main` and only
   receives merges.  Work in your own worktree:

   ```sh
   wt new <task>        # ~/dev/dotfiles-<task> on branch <task>
   ```

   Use a short task name (`binds`, `gaps`).  Reuse an existing
   worktree only if it is yours (check `WORKLOG.md`).

2. **Sign in on `WORKLOG.md` first** (in `~/dotfiles`, the one shared copy,
   not your worktree's): add a line under *Active* with the date, your
   session name, worktree, what you are doing and the files you expect to
   touch.  Read the other active lines; if someone is in the same files,
   message that session (ListAgents / SendMessage) or ask the user first.

3. **Test in a nested session, not the live one:**

   ```sh
   cd ~/dev/dotfiles-<task>
   HYPR_TEST_SCALE=<the main monitor's scale> hypr-test   # opens a window
   eval "$(hypr-test env)"                    # hyprctl / wlrctl now talk to it
   hyprctl clients
   hypr-test shot /tmp/shot.png               # screenshot (not plain grim, see below)
   hypr-test restart                          # after editing hyprland.lua itself
   ```

   Take screenshots with `hypr-test shot`, not plain `grim`: Hyprland doesn't
   draw windows on workspaces nobody is looking at, so when the user is on
   another workspace than the test window, `grim` waits forever.  `shot`
   adds an offscreen output to the test session, moves the window's
   workspace onto it, takes the picture and puts everything back.  For
   several steps (hover, click, then look) use `hypr-test offscreen on`,
   which prints the output's position for `wlrctl pointer`, then `shot`, then
   `hypr-test offscreen off`.

   Autostart doesn't run in it, so there is no bar (the Omarchy shell runs
   only once, in the live session).  Shell settings and plugins can't be
   tested nested: show the diff and say they apply after the merge.  Leave the window open when you're done so
   the user can look and give hints.  Don't move the user's real pointer or
   keyboard, and never exit Hyprland unless the environment points at the
   test session (use `hypr-test stop`).  The user tries binds in the nested
   window with Super+Ctrl+Escape (key passthrough).  Things that can't be tested nested (monitors, VRR,
   input devices, idle / lock, login environment): say so, and test them live
   only with the user's OK.

4. **Commit on your branch; going live is the user's call.**  When done, tell
   the user.  When they say "merge it":

   ```sh
   hypr-test stop ~/dev/dotfiles-<task>
   git -C ~/dev/dotfiles-<task> rebase main    # if someone merged first
   wt done <task>                               # merge into ~/dotfiles (live!), remove the worktree
   ```

   Then move your WORKLOG line to *Done*.

5. **After a merge:** Hyprland reloads by itself.  Shell settings or plugins
   changed: `omarchy-restart-shell`.  New environment variables
   (`~/.config/environment.d`) need a log out and back in: say so.

## Layout

<which folders are in the repo, e.g. "hypr/ (Hyprland), omarchy/ (Omarchy shell
settings), ghostty/">
