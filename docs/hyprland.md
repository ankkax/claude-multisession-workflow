# Hyprland / Omarchy: edit your desktop the same way

Harri also wants Claude to change his Omarchy desktop (keybinds, window
rules, waybar, looks) **while he keeps working in it**.  Same idea as the
website: the live config is never edited directly, each change is made in a
worktree and tried in a **nested Hyprland**, a test desktop running as a
window on his real one.  He merges when he likes it.

```
~/dotfiles                  main branch      linked into ~/.config, what you're using right now
~/dev/dotfiles-binds        branch binds     nested test window 1
~/dev/dotfiles-waybar       branch waybar    nested test window 2
```

This is trickier than a website: Hyprland reloads on every save, so a bad
edit in the live config breaks the desktop you're sitting in.  That's exactly
why nobody edits the live copy.

Current Hyprland (and so current Omarchy) uses a **Lua config**
(`hyprland.lua`); older versions used `hyprland.conf`.  Examples below show
both where they differ.

## 1. Put your config in a git repo (once)

Omarchy keeps two kinds of config:

- `~/.local/share/omarchy/...`: **Omarchy's defaults.**  They belong to
  Omarchy and change with `omarchy-update`.  Don't put them in your repo and
  don't edit them.
- `~/.config/hypr`, `~/.config/waybar`, ...: **your config**, which loads the
  defaults and changes what you want.  This goes into the repo.

Move your config folders into a repo and link them back with GNU Stow:

```sh
sudo pacman -S --needed stow git
mkdir -p ~/dotfiles && cd ~/dotfiles && git init -b main

for app in hypr waybar; do                 # add others you edit: walker, mako, ...
	mkdir -p "$app/.config"
	mv ~/.config/"$app" "$app/.config/"
done
stow hypr waybar                            # ~/.config/hypr -> ~/dotfiles/hypr/.config/hypr ...

git add -A && git commit -m "Omarchy config as it is"
```

Check nothing changed: `ls -l ~/.config/hypr` shows a link into
`~/dotfiles`, and Hyprland still looks the same (`hyprctl reload`).

## 2. Install the helpers

```sh
git clone https://github.com/ankkax/claude-multisession-workflow.git ~/src/claude-multisession-workflow
install -Dm755 ~/src/claude-multisession-workflow/scripts/wt         ~/.local/bin/wt
install -Dm755 ~/src/claude-multisession-workflow/scripts/hypr-test  ~/.local/bin/hypr-test
sudo pacman -S --needed jq
```

`wt` makes the worktrees (the port it hands out is just unused here).
`hypr-test` runs a worktree's config nested:

| Command | What it does |
| --- | --- |
| `hypr-test` | start the nested session for the worktree you're in (opens a window) |
| `eval "$(hypr-test env)"` | point `hyprctl`, `waybar`, `grim` ... in this terminal at the nested session |
| `hypr-test restart` | after editing `hyprland.lua` / `hyprland.conf` itself (other files reload by themselves) |
| `hypr-test stop` | close it (or just close the window) |
| `hypr-test list` | which nested sessions are running |

What it does for you: the nested session uses the **worktree's** files, not
your live ones; **autostart is skipped** (no second waybar, mako, hypridle
...); and `HYPR_TEST=1` is set so your config can tell it's the test one.
Set `HYPR_TEST_SCALE` to your monitor's scale (`hyprctl monitors | grep
scale`) so things in the window look as big as on your desktop.

## 3. Keyboard passthrough (once, in the live config)

Your real Hyprland catches every Super shortcut, so the nested one never
sees them.  Add a toggle that passes all keys to the focused window, then
commit it in `~/dotfiles` (this one small edit is the exception to "never
edit the live copy"; it's what makes testing possible).

Lua (`hyprland.lua`, or a file it requires):

```lua
-- Super+Escape: all keys go to the focused window (nested session, VM)
hl.bind("SUPER + escape", hl.dsp.submap("passthrough"))
hl.define_submap("passthrough", "reset", function()
	hl.bind("SUPER + escape", hl.dsp.submap("reset"))
end)
```

Older `hyprland.conf`:

```ini
bind = SUPER, escape, submap, passthrough
submap = passthrough
bind = SUPER, escape, submap, reset
submap = reset
```

Click into the nested window, press Super+Escape, try its binds, press
Super+Escape again to get your own back.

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
   workspace 2"*, *"give waybar a clock with seconds"*.
2. Claude makes `~/dev/dotfiles-<task>`, signs in on the work log, edits
   there, starts `hypr-test` and leaves the window open for you.
3. Look at it, try binds (Super+Escape), give hints.  Claude's edits show
   up in the window as it saves.
4. Say **"merge it"**: the change is merged into `~/dotfiles`, and since
   `~/.config/hypr` points there, your real desktop reloads with it.

You keep working the whole time; only the merge touches your real desktop.

## What a nested session can't test

Monitors, VRR, input devices (touchpad, tablet), idle, lock, suspend, and
things that need the real login (environment for apps started at login,
plugins).  Claude should say so and test those live only with your OK, or
tell you to log out and back in after merging.

## Things that do run nested

- **Your config's own Lua/conf files** (binds, rules, looks, animations).
- **Bars and launchers, started by hand** in the nested session:

  ```sh
  eval "$(hypr-test env)"
  waybar -c ~/dev/dotfiles-<task>/waybar/.config/waybar/config.jsonc \
         -s ~/dev/dotfiles-<task>/waybar/.config/waybar/style.css &
  ```

- **Screenshots** for Claude to look at: `grim shot.png` after the `eval`.

## Omarchy notes

- **`omarchy-update` changes the defaults** under `~/.local/share/omarchy`;
  the nested session uses them too, so after an update both look the same.
- **Omarchy's commands can rewrite files in `~/.config`** (resetting a config
  to the default, switching themes).  Now that's your live copy: run
  `git status` in `~/dotfiles` afterwards and commit or undo, and not while a
  session is about to merge.
- **Themes** live under `~/.config/omarchy/current` (not in the repo): a theme
  switch changes the live and nested session alike.
- **Paths:** if your config builds paths like `~/.config/hypr/...` itself, the
  nested session would read your live files.  Use `require(...)` for your
  own Lua files (the nested session finds the worktree's first), or
  `os.getenv("HYPR_CONFIG_DIR")`.  `hypr-test` fixes `~/.config/hypr/` paths
  in `hyprland.conf` itself, but not inside sourced files.
- **Omarchy's scripts expect its programs** (waybar, walker, mako).  If you
  replace one, check the binds and `omarchy-*` scripts that start it.
