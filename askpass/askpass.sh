#!/bin/sh
# SSH_ASKPASS: ssh / git / ssh-add run this when they need a key's password
# and there is no terminal to ask in (or SSH_ASKPASS_REQUIRE=prefer).
#
# Shows askpass.qml with Quickshell and prints the password on stdout;
# exit 1 means cancelled.  ssh passes the question as $1 and sets
# SSH_ASKPASS_PROMPT to "confirm" (yes/no), "none" (message) or nothing
# (password).
#
# askpass.qml is looked for next to this script, then in
# ~/.local/share/askpass-qs/.

here=$(dirname "$(readlink -f "$0")")
qml=$here/askpass.qml
[ -f "$qml" ] || qml=${XDG_DATA_HOME:-$HOME/.local/share}/askpass-qs/askpass.qml

if ! command -v qs >/dev/null 2>&1 || [ ! -f "$qml" ]; then
	echo "askpass: needs quickshell (qs) and $qml" >&2
	exit 1
fi

dir=$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/askpass.XXXXXX") || exit 1
trap 'rm -rf "$dir"' EXIT INT TERM

ASKPASS_PROMPT=${1:-Passphrase:} ASKPASS_KIND=${SSH_ASKPASS_PROMPT:-} ASKPASS_OUT=$dir/reply \
	qs -p "$qml" >/dev/null 2>&1

# the box writes "ok\n<password>" or "cancel", then quits
[ -f "$dir/reply" ] || exit 1
reply=$(cat "$dir/reply")
case $reply in
ok*)
	pass=${reply#ok}
	pass=${pass#?}
	[ -z "${SSH_ASKPASS_PROMPT:-}" ] && printf '%s\n' "$pass"
	exit 0
	;;
*) exit 1 ;;
esac
