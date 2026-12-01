# SSH password box for Hyprland / Omarchy

When git or ssh needs your key's password and there's no terminal to ask in
(an editor pushing, Claude Code running git), you get a pop-up.  This one is
a plain dark box with one field: ssh's question is the placeholder, Enter
unlocks, Escape cancels, a wrong password turns it red.  Yes/no questions
("allow use of key?") show the question with "Enter allow, Esc deny".  On
Omarchy it takes its colours from the current theme.

Together with an ssh agent you type the password **once per login**; after
that the key stays unlocked until you log out.

## Omarchy's own option, and this one

Omarchy has an SSH agent built in (menu: Setup > Security > SSH Agent, or
`omarchy-setup-security-ssh-agent`).  It uses `gcr-ssh-agent`: GNOME's
password dialog, with an option to remember the password in the keyring.
If that's all you want, use it and stop here.

This box is the alternative if you want the prompt to look like the rest of
your desktop.  It uses OpenSSH's own agent, so turn Omarchy's off first if you
had enabled it:

```sh
omarchy-remove-service-ssh-agent      # only if you enabled Omarchy's SSH agent
```

## 1. Quickshell

Omarchy already has it (its shell runs on Quickshell).  On plain Hyprland:
`sudo pacman -S quickshell`.  The box is its own tiny Quickshell program and
doesn't touch the Omarchy shell.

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

## 4. Environment

On Omarchy, the same way Omarchy sets up its own agent: a file in
`~/.config/environment.d/`, read at login by the whole session.

```sh
mkdir -p ~/.config/environment.d
cat > ~/.config/environment.d/90-askpass.conf <<'EOF'
SSH_AUTH_SOCK=$XDG_RUNTIME_DIR/ssh-agent.socket
SSH_ASKPASS=$HOME/.local/bin/askpass-qs
SSH_ASKPASS_REQUIRE=prefer
EOF
```

(On plain Hyprland without a systemd session, put the same in your
`hyprland.lua` instead:
`hl.env("SSH_AUTH_SOCK", os.getenv("XDG_RUNTIME_DIR") .. "/ssh-agent.socket")`,
`hl.env("SSH_ASKPASS", os.getenv("HOME") .. "/.local/bin/askpass-qs")`,
`hl.env("SSH_ASKPASS_REQUIRE", "prefer")`.)

`prefer` means the box is used even in a terminal; leave that line out if
you'd rather type the password in the terminal when there is one.

Log out and back in, so every program starts with the new settings.

## 5. Check

```sh
echo $SSH_AUTH_SOCK $SSH_ASKPASS   # the socket and askpass-qs
ssh-add -D                         # forget unlocked keys
ssh -T git@github.com              # the box appears; after that, no more asking
ssh-add -l                         # your key is listed
```

## Changing the look

On Omarchy the colours come from the current theme's `colors.toml`
(`dark_background` for the box, `selection` for the field,
`bright_foreground` for text, `dark_foreground` for the placeholder, `red`
for a wrong password), so they follow theme switches.  Without Omarchy it
uses Tokyo Night.  Font, size and corners are at the top of
`~/.local/share/askpass-qs/askpass.qml` (`fontFamily`, `implicitWidth: 440`,
`radius: 5` for the box and `radius: 3` for the field); the next prompt uses
your edit.

## How it works

`askpass.sh` runs `qs -p askpass.qml` with the question in an environment
variable.  The box writes the answer to a private temporary file (only
readable by you, passed through stdin so the password never shows up in a
process list), quits, and the script prints the password for ssh and
deletes the file.  If Quickshell isn't installed the script says so and
exits with an error, and ssh reports that it couldn't get the password.
