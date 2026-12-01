# Claude Code: several sessions, one project, no conflicts

A small, practical setup for working on a project with **several Claude Code
sessions at once**, while the **live version keeps running untouched** until
you decide a change is ready.

- Every task gets its **own copy of the project** (a git worktree) on its own
  branch, with its **own dev server** you can open in the browser.
- A shared **work log** shows which session works on what, so two sessions
  don't edit the same files; sessions can message each other.
- You look at the dev version, give hints, and when you're happy you say
  **"merge it"**: the change goes into the live version.

It works for any git project.  The guides below cover a website, your
Hyprland / Omarchy desktop itself, and a nicer SSH password prompt.

## An example

Harri has a laptop with [Omarchy](https://omarchy.org) (Arch + Hyprland).  He
builds his own website and has it running locally at `localhost:3000` from
`~/sites/harri-site`.  He wants to:

- keep that local site as "the real one", always working;
- have Claude make changes on a **dev version** he can open next to it
  (`localhost:3001`, `localhost:3002`, ...);
- run two or three Claude sessions at the same time (say, one on the header,
  one on the contact form) without them breaking each other's work;
- merge a change into the real site only when he likes it.

With this setup he opens Claude Code in `~/sites/harri-site` and says
*"make the header sticky"*.  Claude creates `~/dev/harri-site-header` on a
branch `header`, starts a dev server on port 3001, signs in on the work log
and tells him where to look.  Meanwhile another session works on the
contact form on port 3002.  When the header looks right, Harri says
*"merge it"* and the change is in `~/sites/harri-site`, live at port 3000.

The same goes for his desktop: *"make Super+B open the browser"* is done in a
copy of his Omarchy config and shown in a test Hyprland running as a window,
while he keeps working in his real one.

## Guides

| Guide | For |
| --- | --- |
| [docs/web-dev.md](docs/web-dev.md) | Setting up a website project like Harri's, step by step |
| [docs/how-it-works.md](docs/how-it-works.md) | The rules behind it, the work log, several sessions, tips |
| [docs/hyprland.md](docs/hyprland.md) | Editing your Hyprland / Omarchy desktop the same way, tested in a nested session while you keep working |
| [docs/omarchy-askpass.md](docs/omarchy-askpass.md) | An SSH password box that matches your desktop (follows the Omarchy theme), instead of Omarchy's GNOME-style one |
| [docs/two-computers.md](docs/two-computers.md) | Desktop and laptop: SSH key login both ways, password logins off, letting Claude look at the other computer, one clipboard (LanClip) |

## What's in here

```
templates/CLAUDE.md           rules for Claude in a website project, fill in the <...>
templates/CLAUDE-dotfiles.md  the same for Hyprland / Omarchy dotfiles
templates/WORKLOG.md          the shared work log (not committed)
scripts/wt                    helper: worktree + free port per task, merge when done
scripts/hypr-test             run a worktree's Hyprland config nested, in a window
askpass/                      SSH password box (Quickshell) for Hyprland / Omarchy
```

## Quick start (website)

```sh
git clone https://github.com/ankkax/claude-multisession-workflow.git ~/src/claude-multisession-workflow
install -Dm755 ~/src/claude-multisession-workflow/scripts/wt ~/.local/bin/wt

cd ~/sites/my-site                 # your project, already a git repo
cp ~/src/claude-multisession-workflow/templates/CLAUDE.md .
cp ~/src/claude-multisession-workflow/templates/WORKLOG.md .
echo WORKLOG.md >> .gitignore
$EDITOR CLAUDE.md                  # fill in the <...> parts
git add CLAUDE.md .gitignore && git commit -m "Claude Code workflow"
claude                             # and ask for a change
```

Details and the "why" are in [docs/web-dev.md](docs/web-dev.md).

## Requirements

- [Claude Code](https://docs.anthropic.com/en/docs/claude-code)
- git 2.38 or newer (worktrees), a POSIX shell, `ss` (iproute2) for free ports
- For desktop configs: Hyprland with a Lua config (current Hyprland and
  Omarchy 4; older `hyprland.conf` setups mostly work too), `jq`, GNU Stow
- For the password box: Hyprland (or another Wayland compositor with
  layer-shell) and Quickshell (already on Omarchy)

The Omarchy parts were checked against Omarchy 4.0 (alpha, December 2026).
