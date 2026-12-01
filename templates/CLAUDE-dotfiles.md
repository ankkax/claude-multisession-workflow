# Working in these dotfiles

`~/dotfiles` is the **live config**: `~/.config/hypr`, `~/.config/waybar`, ...
are links into it (GNU Stow), so every saved file here changes the desktop
the user is working in right now.  Hyprland reloads on save.  Several Claude
sessions may be working here at the same time.

<If Omarchy:> Omarchy's defaults are in `~/.local/share/omarchy`; they belong
to Omarchy (`omarchy-update` replaces them).  Never edit them; change things
in this repo's files instead.

## Rules

1. **Never edit in `~/dotfiles` directly.**  It stays on `main` and only
   receives merges.  Work in your own worktree:

   ```sh
   wt new <task>        # ~/dev/dotfiles-<task> on branch <task>
   ```

   Use a short task name (`binds`, `waybar-clock`).  Reuse an existing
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
   eval "$(hypr-test env)"                    # hyprctl / grim / waybar now talk to it
   hyprctl clients; grim /tmp/shot.png
   hypr-test restart                          # after editing hyprland.lua itself
   ```

   Autostart doesn't run in it; start a bar etc. by hand from the worktree's
   config if the task needs it.  Leave the window open when you're done so
   the user can look and give hints.  Don't move the user's real pointer or
   keyboard, and never `hyprctl dispatch exit` unless the environment points
   at the test session.  Things that can't be tested nested (monitors, VRR,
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

5. **After a merge:** Hyprland reloads by itself.  <e.g. "waybar: `omarchy-restart-waybar`
   or `killall -SIGUSR2 waybar`">.  New environment variables and plugins need
   a log out and back in: say so.

## Layout

<which folders are in the repo, e.g. "hypr/ (Hyprland, Lua: hyprland.lua requires
the files in conf/), waybar/, mako/">
