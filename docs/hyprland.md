# Hyprland / Omarchy: edit your desktop the same way

Harri also wants Claude to change his Omarchy desktop (keybinds, window
rules, looks, the bar) **while he keeps working in it**.  Same idea as the
website: the live config is never edited directly, each change is made in a
worktree and tried in a **nested Hyprland**, a test desktop running as a
window on his real one.  He merges when he likes it.

```
~/dotfiles                  main branch      linked into ~/.config, what you're using right now
~/dev/dotfiles-binds        branch binds     nested test window 1
~/dev/dotfiles-rules        branch rules     nested test window 2
```

This is trickier than a website: Hyprland reloads on every save, so a bad
edit in the live config breaks the desktop you're sitting in.  That's exactly
why nobody edits the live copy.

Written against Omarchy 4 (4.0 alpha, December 2026: Hyprland with a Lua config, the Omarchy shell
built on Quickshell).  For plain Hyprland the same steps work; skip the
Omarchy parts.

## What is yours and what is Omarchy's

| Where | What | In your repo? |
| --- | --- | --- |
| `/usr/share/omarchy` (`$OMARCHY_PATH`) | Omarchy's defaults: Hyprland config, the shell, scripts.  Updated with the system. | No, never edit |
| `~/.config/hypr/` | Your Hyprland config: `hyprland.lua` loads Omarchy's defaults, then `monitors.lua`, `input.lua`, `bindings.lua`, `looknfeel.lua`, `autostart.lua` | **Yes** |
| `~/.config/omarchy/` | Your shell settings (`shell.json`: bar layout and plugins; `shell.toml`: theme overrides), plugins, hooks | Yes, if you change them |
| `~/.local/state/omarchy/` | Generated state: current theme, monitor panel choices, ... | No |

## 1. Put your config in a git repo (once)

Move your config folders into a repo and link them back with GNU Stow:

```sh
sudo pacman -S --needed stow git jq
mkdir -p ~/dotfiles && cd ~/dotfiles && git init -b main

for app in hypr omarchy; do                # add others you edit: ghostty, kitty, ...
	mkdir -p "$app/.config"
	mv ~/.config/"$app" "$app/.config/"
done
stow hypr omarchy                          # ~/.config/hypr -> ~/dotfiles/hypr/.config/hypr ...

git add -A && git commit -m "Omarchy config as it is"
```

Check: `ls -l ~/.config/hypr` shows a link into `~/dotfiles`, and
`hyprctl reload` changes nothing.

## 2. Install the helpers

```sh
git clone https://github.com/ankkax/claude-multisession-workflow.git ~/src/claude-multisession-workflow
install -Dm755 ~/src/claude-multisession-workflow/scripts/wt         ~/.local/bin/wt
install -Dm755 ~/src/claude-multisession-workflow/scripts/hypr-test  ~/.local/bin/hypr-test
```

`wt` makes the worktrees (it also hands out a port, which you can ignore
here).  `hypr-test` runs a worktree's config nested:

| Command | What it does |
| --- | --- |
| `hypr-test` | start the nested session for the worktree you're in (opens a window) |
| `eval "$(hypr-test env)"` | point `hyprctl`, `grim` ... in this terminal at the nested session |
| `hypr-test restart` | after editing `hyprland.lua` itself (the files it `require`s reload by themselves) |
| `hypr-test stop` | close it (or just close the window) |
| `hypr-test list` | which nested sessions are running |
| `hypr-test shot [file.png]` | screenshot of the nested session, also when its window is on a workspace you aren't looking at |
| `hypr-test offscreen on` / `off` | keep the offscreen output `shot` uses, for several steps (hover, then shot) |

What it takes care of:

- **The worktree's files are used**, not your live ones.  Omarchy's
  `hyprland.lua` loads your files as `require("hypr.bindings")` and its
  `bootstrap.lua` points that at `~/.config`; `hypr-test` puts the worktree in
  front again, so `hypr.bindings` is the worktree's `bindings.lua`.  Omarchy's
  defaults still come from `/usr/share/omarchy`, as in your real session.
- **Autostart is skipped**: no second Omarchy shell, monitor watcher, ...
- **`HYPR_TEST=1`** is set, so your config can tell it's the test one.
- **Screenshots work while you look elsewhere.**  Hyprland doesn't draw
  windows on hidden workspaces, so plain `grim` on the nested session waits
  forever once you switch away from its window.  `hypr-test shot` adds a
  headless output ("SHOT", the same size and scale as the window) inside the
  nested session, swaps the window's workspace onto it, grabs it and puts it
  back.  Your real desktop, pointer and keyboard aren't touched.
- **`HYPR_TEST_SCALE`** sets the window's scale.  Use your monitor's
  (`hyprctl monitors | grep scale`) to see things at their real size.

## 3. Keyboard passthrough (once, in the live config)

Your real Hyprland catches every Super shortcut, so the nested one never
sees them.  Add a toggle that passes all keys to the focused window.  This
one small edit goes straight into `~/dotfiles` (commit it); it's what makes
testing possible.

Omarchy already uses Super+Escape for the system menu, so this uses
**Super+Ctrl+Escape**.  In `~/.config/hypr/bindings.lua`:

```lua
-- Super+Ctrl+Escape: all keys go to the focused window (nested Hyprland, VM)
hl.bind("SUPER + CTRL + ESCAPE", hl.dsp.submap("passthrough"))
hl.define_submap("passthrough", "reset", function()
	hl.bind("SUPER + CTRL + ESCAPE", hl.dsp.submap("reset"))
end)
```

Click into the nested window, press Super+Ctrl+Escape, try its binds, press
it again to get your own back.

(Older Hyprland with `hyprland.conf` instead of Lua:
`bind = SUPER CTRL, escape, submap, passthrough`, `submap = passthrough`,
`bind = SUPER CTRL, escape, submap, reset`, `submap = reset`.)

## 4. Rules for Claude

```sh
cd ~/dotfiles
cp ~/src/claude-multisession-workflow/templates/CLAUDE-dotfiles.md CLAUDE.md
cp ~/src/claude-multisession-workflow/templates/WORKLOG.md .
echo WORKLOG.md >> .gitignore
$EDITOR CLAUDE.md                   # check the <...> parts
git add CLAUDE.md .gitignore && git commit -m "Claude Code workflow"
```

## 5. Day to day

1. `cd ~/dotfiles && claude`, then ask: *"make Super+B open the browser on
   workspace 2"*, *"more gaps between windows"*.
2. Claude makes `~/dev/dotfiles-<task>`, signs in on the work log, edits
   there, starts `hypr-test` and leaves the window open for you.
3. Look at it, try binds (Super+Ctrl+Escape), give hints.  Claude's edits
   show up in the window as it saves.
4. Say **"merge it"**: the change is merged into `~/dotfiles`, and since
   `~/.config/hypr` points there, your real desktop reloads with it.

You keep working the whole time; only the merge touches your real desktop.

## The Omarchy shell (bar, menus, panels)

The bar and menus are the **Omarchy shell**, one Quickshell program from
`/usr/share/omarchy/shell`.  It doesn't run in the nested session (only one
copy runs, and it belongs to your real desktop).  So for shell changes:

- **Settings** (`~/.config/omarchy/shell.json`: bar layout, which plugins;
  `shell.toml`: theme overrides): change them in the worktree, look at the
  diff, merge, and the live shell picks them up (`shell.toml` is watched;
  for `shell.json` run `omarchy-restart-shell` if it doesn't).
- **Your own plugins** (`~/.config/omarchy/plugins/<id>/`): same, and restart
  the shell after merging (`omarchy-restart-shell`).

If the shell ever misbehaves after a merge: `git -C ~/dotfiles revert HEAD`,
then `omarchy-restart-shell`.

## What a nested session can't test

Monitors, VRR, input devices (touchpad, tablet), idle, lock, suspend, the
shell (see above), and things that need the real login (environment for
apps, plugins).  Claude should say so and test those live only with your OK,
or tell you to log out and back in after merging.

## Omarchy notes

- **Updates change the defaults** in `/usr/share/omarchy`; the nested session
  uses them too, so after an update both look the same.
- **Omarchy's refresh commands** (`omarchy-refresh-config`,
  `omarchy-refresh-hyprland`, `omarchy-refresh-shell`, ...) put Omarchy's
  version of a file back into `~/.config`.  Now that's your live copy: run
  `git status` in `~/dotfiles` afterwards and commit or undo, and not while a
  session is about to merge.
- **Themes** are generated state (`~/.local/state/omarchy/current`), not in
  the repo; a theme switch changes the live and nested session alike.
- **Monitors**: the monitor panel saves its choices in
  `~/.local/state/omarchy/monitors`; the nested session's window gets its own
  monitor line from `hypr-test`, so the panel doesn't affect it.
- **Bindings**: Omarchy's helpers `o.bind` / `o.rebind` (in `bindings.lua`)
  and `omarchy menu keybindings --print` to see what's taken.
- **Paths**: if a file of yours builds paths like `~/.config/hypr/...` itself,
  the nested session reads your live file there.  Use `require("hypr.x")`
  like Omarchy does, or `os.getenv("HYPR_CONFIG_DIR")`.
