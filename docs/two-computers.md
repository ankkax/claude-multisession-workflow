# Two computers: SSH between them, and one clipboard

Harri has a desktop and an Omarchy laptop on the same home network.  He
wants to:

- log in from one to the other **with a key, no password**, both ways, and
  have password logins switched off;
- let Claude Code on the desktop **look at files on the laptop** (say, a
  Quickshell app he wrote there) without copying them around by hand;
- **copy text on one, paste it on the other**.

Below, the *other computer* is the one you log in to, the *this computer*
the one you sit at.  Do it once in each direction for "both ways".  Example
addresses: desktop `192.168.1.10`, laptop `192.168.1.20`.

## 1. SSH server on the other computer

**Omarchy:**

```sh
omarchy-setup-security-sshd
```

It installs and starts the SSH server and opens Omarchy's firewall (ufw) for
it.

**Plain Arch:**

```sh
sudo pacman -S --needed openssh
sudo systemctl enable --now sshd
sudo ufw allow from 192.168.1.0/24 to any port 22 proto tcp   # only if you use ufw
```

Its address: `ip -br a` (the `192.168…` one).  If your router hands out new
addresses now and then, give it a fixed one there (DHCP reservation).

> `ssh` just sits there and then says *Connection timed out*?  A firewall
> drops it: open port 22 as above.  *Connection refused* means the SSH
> server isn't running.

## 2. Your key on the other computer

On **this** computer (make a key first if you have none:
`ssh-keygen -t ed25519`):

```sh
ssh-copy-id harri@192.168.1.20
```

It asks once whether to trust the other computer (check the fingerprint,
answer yes) and once for its password.  Then `ssh harri@192.168.1.20` logs
in without a password.

With the [askpass box](omarchy-askpass.md) both questions come as pop-ups:
*Trust new host 192.168.1.20?* (Enter), then the password.

A short name saves typing, in `~/.ssh/config`:

```
Host laptop
    HostName 192.168.1.20
    User harri
```

Now `ssh laptop`, `scp file laptop:`, and for tools: `laptop`.

## 3. Keys only: no password logins

On the **other** computer, once your key works:

```sh
printf 'PasswordAuthentication no\nPermitRootLogin no\n' | sudo tee /etc/ssh/sshd_config.d/10-keys-only.conf
sudo sshd -t && sudo systemctl reload sshd
```

`sshd -t` checks the settings first, so a typo can't lock you out, and a
session you have open stays open.  The `10-` matters: sshd takes the first
value it finds, and the files are read in name order.

Check from **this** computer; it should say `Permission denied (publickey)`
and not ask anything:

```sh
ssh -o BatchMode=yes -o PreferredAuthentications=none harri@192.168.1.20 true
```

(`publickey,password` means passwords still work.)  Undo: remove the file
and `sudo systemctl reload sshd`.

From now on `ssh-copy-id` can't add a new computer's key (it needs the
password).  Add it from a computer that can already log in:

```sh
ssh laptop 'cat >> ~/.ssh/authorized_keys' < new-computer.pub
```

## 4. Both ways

Repeat 1-3 the other way round: the SSH server on this computer, the other
computer's key here, keys only here too.

A key **with** a passphrase works for typing `ssh` yourself (asked once per
login, then kept by the agent).  For something that runs by itself (the
clipboard below, scripts), either load the key in the agent at login or use
a separate key without a passphrase just for this, kept to your home
network:

```
Host desktop
    HostName 192.168.1.10
    User harri
    IdentityFile ~/.ssh/id_ed25519_desktop
```

## 5. Claude Code and the other computer

With key login in place, Claude Code on this computer can read the other
one: *"my laptop has a Quickshell app for logging hours, it's
`ssh laptop`, have a look at how it saves the data"*.  It runs `ssh laptop
...` like any command (you approve them as usual).

A good habit to write into the project's `CLAUDE.md`: **read on the other
computer, change nothing there without asking.**  The project and its
worktrees stay on this computer; copy what's needed over with `scp` or git.

## 6. One clipboard: LanClip

[hypr-bits](https://github.com/ankkax/hypr-bits) has **LanClip**: copy
on one computer, **Super+Alt+C**, **Enter**, and it's on the other one's
clipboard (with a notification there).  **Ctrl+G** fetches the other way.
It uses the SSH login from above, nothing else runs in between.

On each computer (Hyprland / Omarchy):

```sh
git clone https://github.com/ankkax/hypr-bits.git ~/src/hypr-bits
~/src/hypr-bits/install.sh lanclip
echo 'require("hypr.hypr_bits")' >> ~/.config/hypr/hyprland.lua   # Omarchy; plain Hyprland: require("hypr_bits")
lanclip host laptop            # on the desktop; on the laptop: lanclip host desktop
```

Without the box, from a terminal: `echo hi | lanclip send -`,
`lanclip get -`.

**A Mac** works too, for the command (not the box): copy
`hypr-bits/bin/lanclip` to the Mac, `lanclip host` your Linux machine, and
put `lanclip send` / `lanclip get` on keys (Shortcuts app, Raycast...).  For
the Linux side to reach the Mac turn on **System Settings → General →
Sharing → Remote Login**.  *(Not tested on a Mac yet.)*

## Troubleshooting

| Seen | Means |
| --- | --- |
| `Connection timed out` | firewall on the other computer (step 1) |
| `Connection refused` | SSH server not running there |
| `Host key verification failed`, no question shown | an old askpass that fails under `ssh-copy-id`; update the [askpass box](omarchy-askpass.md), or run `SSH_ASKPASS_REQUIRE=never ssh-copy-id ...` to answer in the terminal |
| `Permission denied (publickey)` | your key isn't on the other computer, or ssh offers another one: set `IdentityFile` for the host in `~/.ssh/config` |
| `REMOTE HOST IDENTIFICATION HAS CHANGED` | the other computer was reinstalled, or the address now belongs to another machine.  If you know which: `ssh-keygen -R 192.168.1.20` and connect again |
