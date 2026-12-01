# Desktop configs (Hyprland, Omarchy)

The same workflow for dotfiles.  This is the trickiest case: the "live copy"
is the desktop you are sitting in, and Hyprland reloads on every save, so one
bad edit can break your keybinds or bar.

## Put the config in a repo and link it

Keep `~/.config/hypr` (and waybar, quickshell, ...) in a git repo and link it
back with GNU Stow (`sudo pacman -S stow`):

```sh
mkdir -p ~/dotfiles/hypr/.config
mv ~/.config/hypr ~/dotfiles/hypr/.config/
cd ~/dotfiles && git init -b main && stow hypr
git add -A && git commit -m "Hyprland config"
```

`~/.config/hypr` is now a link into `~/dotfiles`, which is the live copy.
Worktrees go to `~/dev/dotfiles-<task>` as usual.

## Test in a nested session

Hyprland started from a terminal inside Hyprland opens as a window.  Point
it at the worktree's config:

```sh
Hyprland --config ~/dev/dotfiles-<task>/hypr/.config/hypr/hyprland.conf &
hyprctl instances              # find the nested one
hyprctl -i 1 clients           # talk to it (index from the list)
```

Things inside it (a bar, a launcher) need its `WAYLAND_DISPLAY` (e.g.
`wayland-2`) and their config from the worktree, e.g.
`WAYLAND_DISPLAY=wayland-2 waybar -c ~/dev/dotfiles-<task>/waybar/.config/waybar/config.jsonc`.

Worth doing:

- **Wrap it in a script** (start / stop / print the env for one worktree) and
  mention it in rule 3 of `CLAUDE.md`, so Claude can test on its own.
- **Use your monitor's scale** in the nested session, or everything looks
  bigger and rounder there than it will on your desktop.
- **Keep it open** when a session is done, so you can look and give hints.
- Things a nested session can't test: monitors, VRR, input devices, idle and
  lock.  Have Claude say so and test those live only with your OK.

## Keyboard passthrough

Super shortcuts are caught by your real session, so the nested one never
sees them.  A submap that passes every key through, toggled with
Super+Escape:

```ini
# hyprland.conf
bind = SUPER, escape, submap, passthrough
submap = passthrough
bind = SUPER, escape, submap, reset
submap = reset
```

## Omarchy notes

- **Your config is `~/.config/...`; Omarchy's defaults are in
  `~/.local/share/omarchy`.**  Only put `~/.config/...` in your repo.  The
  defaults belong to Omarchy and change with `omarchy-update`; your
  `hyprland.conf` sources them, so the nested session gets them too.
- **Omarchy's own commands can rewrite files in `~/.config`** (resetting a
  config to the default, switching themes).  With the folders linked, that
  writes into your live copy: run `git status` in the repo afterwards and
  commit or undo, and not while a session is about to merge.
- **Themes** are linked under `~/.config/omarchy/current`.  Configs that read
  colours from there follow theme changes; anything with colours written in
  (like the password box in this repo) you change by hand.
- **Omarchy's scripts expect its programs** (waybar, walker, mako).  If you
  replace one, check the binds and `omarchy-*` scripts that start it.
- Tell Claude in `CLAUDE.md` which folders are yours, that
  `~/.local/share/omarchy` is not to be edited, and how to start the nested
  session.
