# SSH password box for Hyprland / Omarchy

When git or ssh needs your key's password and there's no terminal to ask in
(an editor pushing, Claude Code running git), you get a pop-up.  This one is
a plain dark box with one field, in Tokyo Night colours: ssh's question is
the placeholder, Enter unlocks, Escape cancels, a wrong password turns it red.
Yes/no questions ("allow use of key?") show the question with "Enter allow,
Esc deny".

Combined with an ssh agent you type the password **once per login**; after
that the key stays unlocked until you log out.

## 1. Install Quickshell

```sh
sudo pacman -S quickshell
```

(The box is a tiny Quickshell program; it doesn't need or touch a Quickshell
bar.)

## 2. Put the files in place

```sh
git clone https://github.com/ankkax/claude-multisession-workflow.git ~/src/claude-multisession-workflow
cd ~/src/claude-multisession-workflow/askpass
install -Dm755 askpass.sh   ~/.local/bin/askpass-qs
install -Dm644 askpass.qml  ~/.local/share/askpass-qs/askpass.qml
```

Try it:

```sh
~/.local/bin/askpass-qs "Enter passphrase for key '$HOME/.ssh/id_ed25519': "
```

The box shows up; whatever you type is printed after Enter.

## 3. ssh agent, keys added on first use

```sh
systemctl --user enable --now ssh-agent.socket
printf 'Host *\n\tAddKeysToAgent yes\n' >> ~/.ssh/config
```

If your setup already starts an agent (check `echo $SSH_AUTH_SOCK` in a
terminal), keep that one and skip the `systemctl` line and the
`SSH_AUTH_SOCK` line below.

## 4. Tell Hyprland

Add to your Hyprland config (`~/.config/hypr/hyprland.lua`, or a file it
requires; if you keep the config in a repo as in [hyprland.md](hyprland.md),
do it in a worktree like any other change).

Lua (current Hyprland and Omarchy):

```lua
local home = os.getenv("HOME")
hl.env("SSH_AUTH_SOCK", os.getenv("XDG_RUNTIME_DIR") .. "/ssh-agent.socket")
hl.env("SSH_ASKPASS", home .. "/.local/bin/askpass-qs")
hl.env("SSH_ASKPASS_REQUIRE", "prefer")
```

Older `hyprland.conf` (doesn't expand `$HOME`; use your real path and user
id from `id -u`):

```ini
env = SSH_AUTH_SOCK,/run/user/1000/ssh-agent.socket
env = SSH_ASKPASS,/home/harri/.local/bin/askpass-qs
env = SSH_ASKPASS_REQUIRE,prefer
```

`prefer` means the box is used even in a terminal; leave that line out if
you'd rather type the password in the terminal when there is one.

Log out and back in, so every program starts with the new settings.

## 5. Check

```sh
ssh-add -D                    # forget unlocked keys
ssh -T git@github.com         # the box appears; after that, no more asking
ssh-add -l                    # your key is listed
```

## Changing the look

The colours and font are at the top of `askpass.qml` (`boxColor`,
`fieldColor`, `textColor`, `dimColor`, `alertColor`, `fontFamily`).  Edit
`~/.local/share/askpass-qs/askpass.qml`; the next prompt uses it.  The size is
`implicitWidth: 440`, the corners `radius: 5` (box) and `radius: 3` (field).

## How it works

`askpass.sh` runs `qs -p askpass.qml` with the question in an environment
variable.  The box writes the answer to a private temporary file (only
readable by you, passed through stdin so the password never shows up in a
process list), quits, and the script prints the password for ssh and
deletes the file.  If Quickshell isn't installed the script says so and
exits with an error, and ssh reports that it couldn't get the password.
